import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "js/FingerprintModel.js" as FingerprintModel
import "qml/lock"

Item {
  id: root

  property var shell: null
  property var publishSessionLocked: null
  property string omarchyPath: ""

  readonly property string home: Quickshell.env("HOME")
  readonly property string stateHome: home + "/.local/state"
  readonly property string userName: Quickshell.env("USER") || Quickshell.env("LOGNAME")
  readonly property string currentBackgroundLink: stateHome + "/omarchy/current/background"
  readonly property string vendorsScript: Qt.resolvedUrl("scripts/python/vendors.py").toString().replace(/^file:\/\//, "")
  readonly property string posterScript: Qt.resolvedUrl("scripts/bash/poster.sh").toString().replace(/^file:\/\//, "")
  readonly property string backgroundInfoScript: Qt.resolvedUrl("scripts/bash/background-info.sh").toString().replace(/^file:\/\//, "")
  readonly property string fingerprintCheckScript: Qt.resolvedUrl("scripts/bash/fingerprint-check.sh").toString().replace(/^file:\/\//, "")
  readonly property string strandedLockCheckScript: Qt.resolvedUrl("scripts/bash/stranded-lock-check.sh").toString().replace(/^file:\/\//, "")
  readonly property string wakeScript: Qt.resolvedUrl("scripts/bash/wake.sh").toString().replace(/^file:\/\//, "")
  readonly property string blankScript: Qt.resolvedUrl("scripts/bash/blank.sh").toString().replace(/^file:\/\//, "")
  readonly property string userInfoScript: Qt.resolvedUrl("scripts/bash/user-info.sh").toString().replace(/^file:\/\//, "")
  property string resolvedUsername: root.userName
  property string resolvedFullName: ""
  property string resolvedAvatarPath: ""
  property int lastVendorHour: -1
  property bool vendorResolveQueued: false
  property var vendorLoopFrames: []
  property int vendorLoopIndex: 0
  property string vendorLoopKey: ""
  readonly property int vendorLoopIntervalMs: {
    var v = lockConfig.vendor || {};
    var sec = Number(v.loopInterval !== undefined ? v.loopInterval : 0.5);
    if (!isFinite(sec))
      sec = 0.5;
    return Math.max(100, Math.min(60000, Math.round(sec * 1000)));
  }
  readonly property bool vendorLoopRunning: lockConfig.enabled && ((root.locked && !root.displayBlanked) || root.previewVisible) && !!(lockConfig.vendor && lockConfig.vendor.enabled === true && String(lockConfig.vendor.hourMode || "auto") === "loop" && root.vendorLoopFrames.length > 1)

  property bool lockRequested: false
  property bool pendingSessionLock: false
  property bool displayBlanked: false
  property bool authenticatingPassword: false
  property bool fingerprintAuthenticating: false
  property bool passwordPamConfigured: false
  property bool fingerprintConfigured: false
  property int fingerprintUnreachedStreak: 0
  property bool fingerprintAttemptReachedDevice: false
  property bool fingerprintAttemptFastError: false
  property double fingerprintAttemptPromptedAtMs: 0
  property double fingerprintLastNudgeMs: 0
  property double fingerprintLastSettleMs: 0
  property double fingerprintResumedAtMs: 0
  property int fingerprintProbeStreak: 0
  // While the lock has the displays off no new attempt starts, so the reader
  // isn't held awake all night; any wake starts it again.
  property bool fingerprintPaused: false
  // The sleep watch is stopped while paused, so a sleep seen after the
  // pre-suspend lock request is marked here instead.
  property bool fingerprintSleptWhilePaused: false
  // When the armed retry is due, so time spent blank counts toward it.
  property double fingerprintRetryDueMs: 0
  // The backoff the armed retry was set to; a wake shortens the timer to the
  // remaining wait, so the input guard reads the tier from here instead.
  property int fingerprintRetryBackoffMs: 0
  // Outputs the lock last saw, so only a display arriving counts as a wake.
  property int knownScreenCount: 0
  property bool previewVisible: false
  property string enteredPassword: ""
  property string pendingPassword: ""
  property string failureMessage: ""
  property int failedAttempts: 0
  property string backgroundPath: ""
  property string videoPosterPath: ""
  property int backgroundVersion: 0
  // The wallpaper file's mtime and size. The lock caches its wallpaper by
  // version, so a file overwritten in place must bump the version too.
  property string backgroundSignature: ""
  property string lastEvent: "init"
  property string lastEventAt: ""
  readonly property bool videoBackground: Util.isVideoPath(backgroundPath)
  property bool strandedLock: false
  property bool strandedLockResolved: false

  LockConfig {
    id: lockConfig
  }

  Commons.Translations {
    id: lockStrings
    directory: Qt.resolvedUrl("i18n")
  }

  // The display blank run-up is user-configurable. Stock omarchy.lock hardcodes
  // 5 s; the default here is 3 min so an animated lock background stays visible.
  readonly property int blankAfterMs: lockConfig.blankAfterMs
  readonly property bool blankTimerEnabled: lockConfig.blankEnabled

  Connections {
    target: lockConfig
    function onDataChanged() {
      root.refreshBackground();
      if (!root.currentlyLocked() || !root.blankTimerEnabled) {
        idleBlankTimer.stop();
        return;
      }
      // Pick up a new timeout when lock.json is edited while already locked.
      root.armBlankTimer();
    }
  }

  Stats {
    id: lockStats
    config: lockConfig
    active: (root.locked && !root.displayBlanked) || root.previewVisible
  }

  readonly property bool locked: lockRequested || sessionLock.locked || sessionLock.secure
  readonly property bool sessionLocked: locked || strandedLock
  function syncSessionLocked() {
    if (typeof publishSessionLocked === "function")
      publishSessionLocked(currentlyLocked() || strandedLock);
  }
  onSessionLockedChanged: syncSessionLocked()
  onLockRequestedChanged: syncSessionLocked()
  onPublishSessionLockedChanged: syncSessionLocked()

  // Decisions read the lock state afresh. A property binding that missed a change
  // notification once reported locked after an unlock, and a lock request before
  // suspend then took that for done and never locked the session.
  function currentlyLocked() {
    return lockRequested || sessionLock.locked || sessionLock.secure;
  }
  readonly property bool authenticating: authenticatingPassword || fingerprintAuthenticating
  // A prompt clears the unavailable notice before the attempt finishes.
  readonly property bool fingerprintUnavailable: FingerprintModel.isUnavailable(fingerprintProbeStreak) || (fingerprintConfigured && (!fingerprintAttemptReachedDevice || fingerprintAttemptFastError) && FingerprintModel.isUnavailable(fingerprintUnreachedStreak))

  function realScreenCount() {
    var screens = Quickshell.screens || [];
    var count = 0;

    for (var i = 0; i < screens.length; i++) {
      var screen = screens[i];
      if (screen && screen.name && screen.width > 0 && screen.height > 0)
        count += 1;
    }

    return count;
  }

  function hasRealScreen() {
    return realScreenCount() > 0;
  }

  function queueSessionLock() {
    pendingSessionLock = true;
    if (!sessionLockStabilizeTimer.running)
      logEvent("lock-pending: screen-stabilizing");
    sessionLockStabilizeTimer.restart();
    if (!pendingSessionLockTimer.running)
      pendingSessionLockTimer.start();
  }

  function requestSessionLock() {
    if (!lockRequested || sessionLock.locked || sessionLock.secure)
      return;
    if (sessionLockStabilizeTimer.running)
      return;
    if (!hasRealScreen()) {
      if (!pendingSessionLock || lastEvent !== "lock-pending: no-real-screen")
        logEvent("lock-pending: no-real-screen");
      pendingSessionLock = true;
      if (!pendingSessionLockTimer.running)
        pendingSessionLockTimer.start();
      return;
    }

    pendingSessionLock = false;
    pendingSessionLockTimer.stop();
    sessionLock.locked = true;
  }

  // ext-session-lock outlives its client, and a restart carries no lock over, so
  // a session locked this early may be an orphan behind Hyprland's failsafe. It
  // may also be another shell's live lock, which Hyprland would let this one
  // take over and then strand on exit, so the helper answers undetermined while
  // another locker runs. Outputs are often still absent here, so ask until the
  // answer means something.
  function checkStrandedLock() {
    if (strandedLockResolved || strandedLockCheckProc.running)
      return;

    // A lock this shell took is nobody's orphan.
    if (currentlyLocked()) {
      strandedLockResolved = true;
      return;
    }

    strandedLockCheckProc.running = true;
  }

  function recoverStrandedLock() {
    if (!strandedLock || currentlyLocked() || !passwordPamConfigured)
      return;
    strandedLock = false;
    logEvent("lock-stranded: recovering");
    beginLock();
  }

  function refreshStandardBackground(forceSystemDefault) {
    var bg = lockConfig.background || {};
    var raw = !forceSystemDefault && bg.imagePath ? String(bg.imagePath) : "";
    // `imagePath` customizes the lock image; a malformed value (e.g. a stray
    // multi-line paste or a hand-edited config) must not poison `backgroundPath`
    // and break the theme image AND the video poster. Recover a single absolute
    // path; otherwise fall back to the active theme background.
    var selected = raw.split(/\r\n|\r|\n/)[0].trim();
    if (!(selected.length > 0 && selected.charAt(0) === "/"))
      selected = "";
    if (selected.length > 0) {
      if (selected !== root.backgroundPath) {
        root.videoPosterPath = "";
        root.backgroundPath = selected;
        root.backgroundSignature = selected;
        root.backgroundVersion += 1;
      }
      root.refreshPoster();
      return;
    }
    if (!readlinkProc.running)
      readlinkProc.running = true;
  }

  function refreshBackground() {
    if (!lockConfig.enabled) {
      root.refreshStandardBackground(true);
      return;
    }
    var v = lockConfig.vendor || {};
    if (v.enabled === true && String(v.id || "").length > 0) {
      root.lastVendorHour = new Date().getHours();
      var hourMode = String(v.hourMode || "auto");
      var manualHour = v.manualHour !== undefined ? Number(v.manualHour) : 12;
      var loopKey = String(v.id || "") + ":" + String(v.style || "") + ":" + hourMode;
      if (hourMode === "loop" && loopKey === root.vendorLoopKey && root.vendorLoopFrames.length > 0)
        return;
      if (vendorResolveProc.running) {
        root.vendorResolveQueued = true;
        return;
      }
      root.vendorResolveQueued = false;
      vendorResolveProc.command = [
        "python3",
        root.vendorsScript,
        "resolve",
        String(v.id || ""),
        String(v.style || ""),
        hourMode,
        String(isFinite(manualHour) ? Math.round(manualHour) : 12)
      ];
      vendorResolveProc.running = true;
      return;
    }
    root.vendorLoopFrames = [];
    root.vendorLoopIndex = 0;
    root.vendorLoopKey = "";
    root.refreshStandardBackground();
  }

  function refreshPoster() {
    if (!root.videoBackground) {
      root.videoPosterPath = "";
      return;
    }
    if (posterProc.running)
      return;
    posterProc.sourcePath = root.backgroundPath;
    posterProc.running = true;
  }

  function refreshFingerprintStatus() {
    if (!fingerprintCheckProc.running)
      fingerprintCheckProc.running = true;
  }

  function refreshUserInfo() {
    if (!userInfoProc.running)
      userInfoProc.running = true;
  }

  // Only definitive enrollment results may disable authentication.
  function applyFingerprintProbe(text) {
    var status = FingerprintModel.classifyProbe(text);
    if (status === "unknown") {
      if (fingerprintConfigured)
        return;
      fingerprintProbeStreak += 1;
      if (lockRequested) {
        fingerprintRecheckTimer.interval = FingerprintModel.retryDelayMs(fingerprintProbeStreak);
        fingerprintRecheckTimer.restart();
      }
      return;
    }
    fingerprintProbeStreak = 0;
    fingerprintRecheckTimer.stop();
    fingerprintConfigured = status === "yes";
    if (lockRequested && fingerprintConfigured) {
      // A pending retry already owns the next attempt.
      if (!fingerprintRetryTimer.running)
        startFingerprint();
    } else if (!fingerprintConfigured) {
      // abort() delivers no completion signal, so close the attempt here
      // too; settle returns before arming a retry while unconfigured.
      if (fingerprintPam.active)
        fingerprintPam.abort();
      settleFingerprintAttempt();
      fingerprintRetryTimer.stop();
    }
  }

  function logEvent(event) {
    lastEvent = event;
    lastEventAt = new Date().toISOString();
    console.log("omarchy lock " + lastEventAt + " " + event);
  }

  function resetAuthenticationState() {
    enteredPassword = "";
    pendingPassword = "";
    failureMessage = "";
    failedAttempts = 0;
    authenticatingPassword = false;
    fingerprintAuthenticating = false;
    fingerprintUnreachedStreak = 0;
    fingerprintAttemptFastError = false;
    fingerprintAttemptPromptedAtMs = 0;
    fingerprintLastNudgeMs = 0;
    fingerprintLastSettleMs = 0;
    fingerprintResumedAtMs = 0;
    fingerprintProbeStreak = 0;
    fingerprintPaused = false;
    fingerprintSleptWhilePaused = false;
    fingerprintRecheckTimer.stop();
    fingerprintRetryTimer.stop();
    fingerprintReachTimer.stop();
    fingerprintResumeTimer.stop();
    if (passwordPam.active)
      passwordPam.abort();
    if (fingerprintPam.active)
      fingerprintPam.abort();
  }

  function beginLock() {
    if (!passwordPamConfigured) {
      logEvent("lock-denied: missing-pam");
      return false;
    }

    resetAuthenticationState();
    displayBlanked = false;
    lockRequested = true;
    armBlankTimer();
    logEvent("lock-requested");
    queueSessionLock();

    Qt.callLater(function () {
      root.refreshBackground();
      root.refreshFingerprintStatus();
      if (lockConfig.enabled && lockConfig.user && lockConfig.user.enabled === true)
        root.refreshUserInfo();
    });

    return true;
  }

  function finishUnlock() {
    if (!root.currentlyLocked())
      return;
    lockRequested = false;
    displayBlanked = false;
    pendingSessionLock = false;
    sessionLockStabilizeTimer.stop();
    pendingSessionLockTimer.stop();
    resetAuthenticationState();
    idleBlankTimer.stop();
    sessionLock.locked = false;
    syncSessionLocked();
    logEvent("unlocked");
    runWake();
  }

  function armBlankTimer(delayMs) {
    if (!root.blankTimerEnabled) {
      idleBlankTimer.stop();
      return;
    }
    idleBlankTimer.interval = delayMs || root.blankAfterMs;
    idleBlankTimer.armedAt = Date.now();
    idleBlankTimer.restart();
  }

  function runWake() {
    var wasBlanked = displayBlanked;
    displayBlanked = false;
    if (!wakeProcess.running)
      wakeProcess.running = true;
    if (lockRequested)
      armBlankTimer();
    if (wasBlanked && lockRequested && lockConfig.enabled && lockConfig.vendor && lockConfig.vendor.enabled === true && String(lockConfig.vendor.hourMode || "auto") === "auto") {
      if (new Date().getHours() !== root.lastVendorHour)
        root.refreshBackground();
    }
    resumeFingerprint();
    nudgeFingerprint();
  }

  // An attempt already running is left to finish under its own timeouts, so
  // a slow claim still completes; only the next one waits for a wake.
  function pauseFingerprint() {
    if (fingerprintPaused)
      return;
    fingerprintPaused = true;
    fingerprintRetryTimer.stop();
  }

  // The retry keeps whatever backoff was armed, counting the time spent blank,
  // so a failing reader still gets its idle window; after a sleep it recovers
  // at once, as the sleep watch does.
  function resumeFingerprint() {
    if (!fingerprintPaused)
      return;
    fingerprintPaused = false;
    if (fingerprintSleptWhilePaused) {
      fingerprintSleptWhilePaused = false;
      noteFingerprintResumed();
      fingerprintRetryBackoffMs = FingerprintModel.MATCH_RETRY_MS;
      fingerprintRetryTimer.interval = FingerprintModel.MATCH_RETRY_MS;
    } else {
      fingerprintRetryTimer.interval = Math.max(FingerprintModel.MATCH_RETRY_MS, fingerprintRetryDueMs - Date.now());
    }
    if (lockRequested && fingerprintConfigured && !fingerprintAuthenticating)
      fingerprintRetryTimer.restart();
  }

  // A resume brings no input to wake the lock, so after a lock request the
  // panel and the reader come back once a sleep is seen; the blank countdown
  // then takes both away again if nothing else happens. The idle service
  // repeats the same request without sleeping, so the sleep has to be seen.
  function noteSleepRequested() {
    if (!lockRequested || !fingerprintPaused)
      return;
    // logind holds a suspend for its inhibitor delay, at most 15 seconds here.
    fingerprintResumeTimer.ticksLeft = 20;
    fingerprintResumeTimer.lastTickMs = Date.now();
    fingerprintResumeTimer.restart();
  }

  // User activity advances retries without recreating a busy retry loop.
  function nudgeFingerprint() {
    if (!lockRequested)
      return;
    if (!fingerprintConfigured && fingerprintRecheckTimer.running) {
      var now = Date.now();
      if (FingerprintModel.shouldNudge(now, fingerprintLastNudgeMs, now - FingerprintModel.IDLE_CLEAR_MS, fingerprintRecheckTimer.interval)) {
        fingerprintLastNudgeMs = now;
        fingerprintRecheckTimer.interval = FingerprintModel.MATCH_RETRY_MS;
        fingerprintRecheckTimer.restart();
      }
      return;
    }
    if (!fingerprintConfigured)
      return;
    if (fingerprintPam.active || fingerprintAuthenticating)
      return;
    if (!fingerprintRetryTimer.running)
      return;
    var now = Date.now();
    if (!FingerprintModel.shouldNudge(now, fingerprintLastNudgeMs, fingerprintLastSettleMs, fingerprintRetryBackoffMs))
      return;
    fingerprintLastNudgeMs = now;
    armFingerprintRetry(FingerprintModel.MATCH_RETRY_MS);
  }

  function armFingerprintRetry(delayMs) {
    fingerprintRetryTimer.interval = delayMs;
    fingerprintRetryBackoffMs = delayMs;
    fingerprintRetryDueMs = Date.now() + delayMs;
    if (!fingerprintPaused)
      fingerprintRetryTimer.restart();
  }

  // Reset pre-sleep failures while the resume hook restarts fprintd.
  function noteFingerprintResumed() {
    var now = Date.now();
    if (FingerprintModel.inResumeGrace(now, fingerprintResumedAtMs))
      return;
    logEvent("fingerprint-resume: streak=" + fingerprintUnreachedStreak);
    fingerprintResumedAtMs = now;
    fingerprintUnreachedStreak = 0;
  }

  // A suspended PAM conversation may be orphaned by the daemon restart.
  function restartFingerprintAfterSleep() {
    noteFingerprintResumed();
    if (fingerprintAuthenticating || fingerprintPam.active) {
      if (fingerprintPam.active)
        fingerprintPam.abort();
      settleFingerprintAttempt();
      return;
    }
    if (!fingerprintRetryTimer.running)
      return;
    armFingerprintRetry(FingerprintModel.MATCH_RETRY_MS);
  }

  function runBlank() {
    displayBlanked = true;
    pauseFingerprint();
    if (!blankProcess.running)
      blankProcess.running = true;
  }

  function submitPassword(value) {
    var password = String(value || "");
    if (!lockRequested || authenticatingPassword || password.length === 0)
      return;
    runWake();
    pendingPassword = password;
    failureMessage = "";
    authenticatingPassword = true;

    if (!passwordPam.start()) {
      handlePasswordFailure();
      return;
    }

    Qt.callLater(respondToPasswordPrompt);
  }

  function respondToPasswordPrompt() {
    if (!authenticatingPassword || !passwordPam.active || !passwordPam.responseRequired)
      return;
    passwordPam.respond(pendingPassword);
  }

  // onError and onCompleted can both fire; settle each password attempt once
  // and always clear pendingPassword even if the lock was already dismissed.
  function handlePasswordFailure() {
    if (!authenticatingPassword)
      return;
    authenticatingPassword = false;
    pendingPassword = "";
    if (!lockRequested)
      return;
    enteredPassword = "";
    failedAttempts += 1;
    failureMessage = I18n.t("lock.authenticationFailed").arg(I18n.formatNumber(failedAttempts));
    runWake();
  }

  function startFingerprint() {
    if (!lockRequested || !sessionLock.secure || !fingerprintConfigured || fingerprintPaused)
      return;
    if (fingerprintPam.active || fingerprintAuthenticating)
      return;
    fingerprintAuthenticating = true;
    fingerprintAttemptReachedDevice = false;
    fingerprintAttemptFastError = false;
    fingerprintAttemptPromptedAtMs = 0;
    if (!fingerprintPam.start()) {
      // Pace a failed start while checking whether its PAM configuration was
      // removed; a definitive "no" stops retries and hides the indicator.
      settleFingerprintAttempt();
      refreshFingerprintStatus();
      return;
    }
    // Bound claims that never prompt; a normal verify waits for a finger
    // under pam_fprintd's own timeout after reaching the reader.
    fingerprintReachTimer.restart();
  }

  // A prompt proves the claim landed, so stop waiting for reachability.
  function noteFingerprintReachedDevice() {
    if (fingerprintAttemptReachedDevice)
      return;
    fingerprintAttemptReachedDevice = true;
    fingerprintAttemptPromptedAtMs = Date.now();
    fingerprintReachTimer.stop();
  }

  // abort() gives no completion signal; settle the attempt here.
  function timeoutFingerprintReach() {
    logEvent("fingerprint-reach-timeout");
    if (fingerprintPam.active)
      fingerprintPam.abort();
    settleFingerprintAttempt();
  }

  // onError and onCompleted can both fire; settle each attempt once.
  function settleFingerprintAttempt(deviceError) {
    if (!fingerprintAuthenticating)
      return;
    fingerprintAuthenticating = false;
    fingerprintReachTimer.stop();
    if (!lockRequested || !fingerprintConfigured)
      return;

    // An error can arrive before the sleep watcher notices the wall-clock gap.
    var now = Date.now();
    fingerprintAttemptFastError = !!deviceError && fingerprintAttemptReachedDevice && now - fingerprintAttemptPromptedAtMs < FingerprintModel.FAST_ERROR_MS;
    var usableAttempt = fingerprintAttemptReachedDevice && !fingerprintAttemptFastError;
    if (!usableAttempt && fingerprintSleepWatch.running && FingerprintModel.spannedSleep(now - fingerprintSleepWatch.lastTickMs, fingerprintSleepWatch.interval)) {
      noteFingerprintResumed();
    }

    // Reached attempts are the steady state (one per swipe window), so only
    // the misses and the recovery from them leave a trace.
    var previousStreak = fingerprintUnreachedStreak;
    var inGrace = FingerprintModel.inResumeGrace(now, fingerprintResumedAtMs);
    fingerprintUnreachedStreak = FingerprintModel.nextStreak(previousStreak, usableAttempt, inGrace);
    if (!usableAttempt) {
      var crossed = !FingerprintModel.isUnavailable(previousStreak) && FingerprintModel.isUnavailable(fingerprintUnreachedStreak);
      logEvent((crossed ? "fingerprint-unavailable" : "fingerprint-unreached") + ": streak=" + fingerprintUnreachedStreak);
    } else if (previousStreak > 0) {
      logEvent("fingerprint-recovered: streak=" + previousStreak);
    }
    fingerprintLastSettleMs = now;
    armFingerprintRetry(FingerprintModel.retryDelayMs(fingerprintUnreachedStreak));
  }

  function handleFingerprintFinished(result) {
    if (result === PamResult.Success && lockRequested) {
      // A match after a run of misses is the recovery too; the unlock resets
      // the streak without settling, so log it here or it leaves no trace.
      if (fingerprintUnreachedStreak > 0)
        logEvent("fingerprint-recovered: streak=" + fingerprintUnreachedStreak);
      finishUnlock();
    } else {
      settleFingerprintAttempt(result === PamResult.Error);
    }
  }

  WlSessionLock {
    id: sessionLock

    locked: false

    onSecureStateChanged: {
      root.logEvent("secure=" + secure);
      if (secure) {
        root.pendingSessionLock = false;
        sessionLockStabilizeTimer.stop();
        pendingSessionLockTimer.stop();
        root.startFingerprint();
      }
    }

    onLockStateChanged: {
      root.logEvent("session-locked=" + locked);

      if (locked) {
        root.pendingSessionLock = false;
        sessionLockStabilizeTimer.stop();
        pendingSessionLockTimer.stop();
      }

      if (!locked && root.lockRequested) {
        root.lockRequested = false;
        root.pendingSessionLock = false;
        sessionLockStabilizeTimer.stop();
        pendingSessionLockTimer.stop();
        root.resetAuthenticationState();
        root.runWake();
      }
    }

    WlSessionLockSurface {
      id: lockSurface
      // Right-to-left languages read this window mirrored.
      Binding {
        target: lockSurface.contentItem
        property: "LayoutMirroring.enabled"
        value: Commons.I18n.rightToLeft
      }
      Binding {
        target: lockSurface.contentItem
        property: "LayoutMirroring.childrenInherit"
        value: true
      }

      color: Commons.Color.background

      LockView {
        id: lockView
        anchors.fill: parent
        readonly property var wallpaperRequest: root.lockWallpaperRequest(lockSurface.screen, width, height)
        backgroundPath: root.backgroundPath
        videoPosterPath: root.videoPosterPath
        backgroundVersion: wallpaperRequest.version
        wallpaperDecodeSize: Qt.size(wallpaperRequest.width, wallpaperRequest.height)
        fingerprintConfigured: root.fingerprintConfigured || root.fingerprintUnavailable
        fingerprintUnavailable: root.fingerprintUnavailable
        authenticatingPassword: root.authenticatingPassword
        failureMessage: root.failureMessage
        failedAttempts: root.failedAttempts
        inputEnabled: root.lockRequested
        loadBackground: root.locked
        animationsPaused: root.displayBlanked
        passwordText: root.enteredPassword
        config: lockConfig
        stats: lockStats
        strings: lockStrings
        userUsername: root.resolvedUsername
        userFullName: root.resolvedFullName
        userAutoAvatarPath: root.resolvedAvatarPath
        onPasswordTextEdited: function (password) {
          root.enteredPassword = password;
        }
        onSubmitPassword: function (password) {
          root.submitPassword(password);
        }
        onClearFailureRequested: root.failureMessage = ""
        onWakeRequested: root.runWake()
      }
    }
  }

  PanelWindow {
    id: previewWindow
    // Right-to-left languages read this window mirrored.
    Binding {
      target: previewWindow.contentItem
      property: "LayoutMirroring.enabled"
      value: Commons.I18n.rightToLeft
    }
    Binding {
      target: previewWindow.contentItem
      property: "LayoutMirroring.childrenInherit"
      value: true
    }

    visible: root.previewVisible
    anchors {
      top: true
      bottom: true
      left: true
      right: true
    }
    color: "transparent"
    WlrLayershell.namespace: "omarchy-lock-preview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    LockView {
      anchors.fill: parent
      readonly property var wallpaperRequest: root.lockWallpaperRequest(previewWindow.screen, width, height)
      backgroundPath: root.backgroundPath
      videoPosterPath: root.videoPosterPath
      backgroundVersion: wallpaperRequest.version
      wallpaperDecodeSize: Qt.size(wallpaperRequest.width, wallpaperRequest.height)
      fingerprintConfigured: root.fingerprintConfigured || root.fingerprintUnavailable
      fingerprintUnavailable: root.fingerprintUnavailable
      authenticatingPassword: false
      failureMessage: ""
      failedAttempts: 0
      inputEnabled: false
      loadBackground: root.previewVisible
      passwordText: ""
      config: lockConfig
      stats: lockStats
      strings: lockStrings
      userUsername: root.resolvedUsername
      userFullName: root.resolvedFullName
      userAutoAvatarPath: root.resolvedAvatarPath
    }

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: root.previewVisible = false
    }
  }

  PamContext {
    id: passwordPam
    config: "omarchy-lock-password"
    user: root.userName

    onResponseRequiredChanged: root.respondToPasswordPrompt()
    onPamMessage: root.respondToPasswordPrompt()

    onCompleted: function (result) {
      if (!root.authenticatingPassword)
        return;
      if (!root.lockRequested) {
        root.authenticatingPassword = false;
        root.pendingPassword = "";
        return;
      }
      if (result === PamResult.Success) {
        root.authenticatingPassword = false;
        root.pendingPassword = "";
        root.finishUnlock();
      } else {
        root.handlePasswordFailure();
      }
    }

    onError: function (error) {
      root.handlePasswordFailure();
    }
  }

  PamContext {
    id: fingerprintPam
    config: "omarchy-lock-fingerprint"
    user: root.userName

    onPamMessage: {
      if (!messageIsError)
        root.noteFingerprintReachedDevice();
    }

    onCompleted: function (result) {
      root.handleFingerprintFinished(result);
    }

    onError: function (error) {
      root.settleFingerprintAttempt(true);
    }
  }

  // Third-party plugins cannot look up other services in Omarchy 4.5/4.6+.
  // Keep the hidden preload path so lock wallpaper caching still works locally.
  readonly property var backgroundService: null
  readonly property string lockWallpaperPath: videoBackground ? videoPosterPath : backgroundPath
  readonly property string lockWallpaperUrl: lockWallpaperPath && !Util.isVideoPath(lockWallpaperPath) ? Util.fileUrl(lockWallpaperPath) + (backgroundVersion ? "?v=" + backgroundVersion : "") : ""

  Connections {
    target: root.backgroundService
    function onDisplayedBackgroundChanged() {
      root.refreshBackground();
    }
  }

  function desktopStillEntry(screen) {
    if (!screen || videoBackground || !backgroundPath)
      return null;
    if (!backgroundService || typeof backgroundService.stillCacheEntry !== "function")
      return null;
    return backgroundService.stillCacheEntry(screen, backgroundPath, backgroundSignature);
  }

  function desktopStillPending(screen) {
    if (!screen || lockRequested || videoBackground || !backgroundPath)
      return false;
    if (!backgroundService || typeof backgroundService.stillPending !== "function")
      return false;
    if (readlinkProc.running)
      return true;
    return backgroundService.stillPending(screen, backgroundPath, backgroundSignature);
  }

  function lockWallpaperRequest(screen, fallbackWidth, fallbackHeight) {
    var entry = desktopStillEntry(screen);
    if (entry) {
      return {
        version: entry.version,
        width: entry.width,
        height: entry.height,
        shared: true
      };
    }
    return {
      version: backgroundVersion,
      width: fallbackWidth,
      height: fallbackHeight,
      shared: false
    };
  }

  Variants {
    model: Quickshell.screens

    Image {
      required property var modelData
      // Skip the hidden preload on outputs where the desktop background panel
      // already owns this still (or is probing its native dimensions at startup).
      readonly property bool desktopOwnsOutput: root.desktopStillEntry(modelData) !== null || root.desktopStillPending(modelData)
      visible: false
      source: desktopOwnsOutput ? "" : root.lockWallpaperUrl
      sourceSize.width: modelData.width
      sourceSize.height: modelData.height
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
      cache: true
    }
  }

  Timer {
    id: fingerprintRetryTimer
    interval: FingerprintModel.MATCH_RETRY_MS
    repeat: false
    onTriggered: root.startFingerprint()
  }

  // Detect resume both during an active attempt and during backoff.
  Timer {
    id: fingerprintSleepWatch
    interval: 1000
    repeat: true
    running: root.lockRequested && root.fingerprintConfigured && (!root.fingerprintPaused || root.fingerprintAuthenticating)
    property double lastTickMs: 0
    onRunningChanged: lastTickMs = Date.now()
    onTriggered: {
      var now = Date.now();
      var slept = FingerprintModel.spannedSleep(now - lastTickMs, interval);
      lastTickMs = now;
      if (slept)
        root.restartFingerprintAfterSleep();
    }
  }

  // Timers stand still through a suspend, so the first tick after a resume
  // sees the wall clock jump. Runs only for the seconds after a lock request
  // that a suspend can take to begin.
  Timer {
    id: fingerprintResumeTimer
    interval: 1000
    repeat: true
    property int ticksLeft: 0
    property double lastTickMs: 0
    onTriggered: {
      var now = Date.now();
      var slept = FingerprintModel.spannedSleep(now - lastTickMs, interval);
      lastTickMs = now;
      if (slept && root.lockRequested && root.fingerprintPaused) {
        stop();
        root.fingerprintSleptWhilePaused = true;
        // A panel blanked before the sleep stays dark through the resume, and
        // opening the lid is no input that would light it.
        if (!wakeProcess.running)
          wakeProcess.running = true;
        root.displayBlanked = false;
        root.resumeFingerprint();
        root.armBlankTimer(idleBlankTimer.resumeMs);
      } else if (slept || !root.fingerprintPaused || --ticksLeft <= 0) {
        stop();
      }
    }
  }

  Timer {
    id: fingerprintReachTimer
    interval: FingerprintModel.REACH_TIMEOUT_MS
    repeat: false
    onTriggered: root.timeoutFingerprintReach()
  }

  Timer {
    id: vendorHourTimer
    interval: 30000
    repeat: true
    running: lockConfig.enabled && ((root.locked && !root.displayBlanked) || root.previewVisible) && lockConfig.vendor && lockConfig.vendor.enabled === true && String(lockConfig.vendor.hourMode || "auto") === "auto"
    onTriggered: {
      var nowHour = new Date().getHours();
      if (nowHour !== root.lastVendorHour)
        root.refreshBackground();
    }
  }

  Timer {
    id: vendorLoopTimer
    interval: root.vendorLoopIntervalMs
    repeat: true
    running: root.vendorLoopRunning
    onTriggered: {
      if (!root.vendorLoopFrames || root.vendorLoopFrames.length < 2)
        return;
      root.vendorLoopIndex = (root.vendorLoopIndex + 1) % root.vendorLoopFrames.length;
      var frame = root.vendorLoopFrames[root.vendorLoopIndex];
      if (!frame || !frame.path)
        return;
      var nextPath = String(frame.path);
      if (nextPath !== root.backgroundPath) {
        root.videoPosterPath = "";
        root.backgroundPath = nextPath;
      }
    }
  }

  Process {
    id: vendorResolveProc
    stdout: StdioCollector {
      id: vendorResolveStdout
      waitForEnd: true
    }
    onExited: function (exitCode) {
      var v = lockConfig.vendor || {};
      if (v.enabled !== true) {
        root.vendorLoopFrames = [];
        root.vendorLoopIndex = 0;
        root.vendorLoopKey = "";
        if (root.vendorResolveQueued) {
          root.vendorResolveQueued = false;
          root.refreshBackground();
        }
        return;
      }
      var applied = false;
      if (exitCode === 0) {
        try {
          var parsed = JSON.parse(String(vendorResolveStdout.text || ""));
          if (parsed && parsed.ok && parsed.imagePath && String(parsed.imagePath).charAt(0) === "/") {
            var resolvedMode = String(parsed.hourMode || "auto");
            var resolvedKey = String(parsed.vendorId || "") + ":" + String(parsed.styleId || "") + ":" + resolvedMode;
            if (resolvedMode === "loop" && Array.isArray(parsed.frames) && parsed.frames.length > 0) {
              root.vendorLoopFrames = parsed.frames;
              root.vendorLoopIndex = 0;
              root.vendorLoopKey = resolvedKey;
            } else {
              root.vendorLoopFrames = [];
              root.vendorLoopIndex = 0;
              root.vendorLoopKey = "";
            }
            var nextPath = String(parsed.imagePath);
            var sig = resolvedMode === "loop"
              ? ("vendor-loop:" + resolvedKey)
              : ("vendor:" + String(parsed.vendorId || "") + ":" + String(parsed.styleId || "") + ":" + String(parsed.hour) + ":" + nextPath);
            if (nextPath !== root.backgroundPath) {
              root.videoPosterPath = "";
              root.backgroundPath = nextPath;
              root.backgroundSignature = sig;
              root.backgroundVersion += 1;
            } else if (sig !== root.backgroundSignature) {
              root.backgroundSignature = sig;
              root.backgroundVersion += 1;
            }
            root.refreshPoster();
            applied = true;
          }
        } catch (error) {
          console.warn("veil: failed to parse vendor resolve output:", error);
        }
      }
      if (!applied) {
        root.vendorLoopFrames = [];
        root.vendorLoopIndex = 0;
        root.vendorLoopKey = "";
        root.refreshStandardBackground(false);
      }
      if (root.vendorResolveQueued) {
        root.vendorResolveQueued = false;
        root.refreshBackground();
      }
    }
  }

  Process {
    id: readlinkProc
    command: [root.backgroundInfoScript, root.currentBackgroundLink]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var lines = String(text || "").split("\n");
        var next = String(lines[0] || "").trim();
        var signature = String(lines[1] || "").trim();
        if (next !== root.backgroundPath) {
          root.videoPosterPath = "";
          root.backgroundPath = next;
          root.backgroundSignature = signature;
          root.backgroundVersion += 1;
        } else if (signature !== root.backgroundSignature) {
          root.backgroundSignature = signature;
          root.backgroundVersion += 1;
        }
        root.refreshPoster();
      }
    }
  }

  Process {
    id: posterProc
    property string sourcePath: ""
    command: [root.posterScript, sourcePath]
    stdout: StdioCollector {
      id: posterOutput
      waitForEnd: true
    }
    onExited: function (exitCode) {
      if (sourcePath !== root.backgroundPath) {
        root.refreshPoster();
      } else {
        root.videoPosterPath = exitCode === 0 ? String(posterOutput.text || "").trim() : "";
      }
    }
  }

  // Keep fprintd errors distinguishable from an explicit empty enrollment.
  Process {
    id: fingerprintCheckProc
    command: [root.fingerprintCheckScript]
    stdout: StdioCollector {
      id: fingerprintCheckStdout
      waitForEnd: true
    }
    onExited: root.applyFingerprintProbe(fingerprintCheckStdout.text)
  }

  // Retries a probe that could not reach fprintd, paced like the attempt
  // retries so a daemon that stays unreachable is asked about ever less often.
  Timer {
    id: fingerprintRecheckTimer
    interval: FingerprintModel.ERROR_RETRY_BASE_MS
    repeat: false
    onTriggered: root.refreshFingerprintStatus()
  }

  Process {
    id: strandedLockCheckProc
    // $PPID is this shell: a crash re-execs in place, so its pid is the one to skip.
    command: [root.strandedLockCheckScript]
    onExited: function (exitCode) {
      // No output to read the lock off yet.
      if (exitCode === 2)
        return;
      root.strandedLockResolved = true;

      // A lock taken while this was in flight is this shell's own.
      root.strandedLock = exitCode === 0 && !root.currentlyLocked();
      root.recoverStrandedLock();
    }
  }

  Process {
    id: wakeProcess
    command: [root.wakeScript]
  }

  Process {
    id: blankProcess
    command: [root.blankScript]
  }

  Process {
    id: userInfoProc
    command: [root.userInfoScript]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var lines = String(text || "").split("\n");
        for (var i = 0; i < lines.length; i++) {
          var line = lines[i];
          var eq = line.indexOf("=");
          if (eq <= 0)
            continue;
          var key = line.slice(0, eq);
          var val = line.slice(eq + 1).trim();
          if (key === "username" && val.length > 0)
            root.resolvedUsername = val;
          else if (key === "fullName")
            root.resolvedFullName = val;
          else if (key === "avatarPath")
            root.resolvedAvatarPath = val;
        }
      }
    }
  }

  Timer {
    id: idleBlankTimer
    // A resume reaches this as soon as the kernel thaws, seconds before the
    // panel lights (on NVIDIA it waits out a VT switch and a modeset), so the
    // idle run-up blanked the lock just as it appeared. Never longer than the
    // idle window the user chose.
    readonly property int resumeMs: Math.min(15000, Math.max(1000, root.blankAfterMs))
    interval: Math.max(1000, root.blankAfterMs)
    repeat: false
    property double armedAt: 0
    onTriggered: {
      if (!root.blankTimerEnabled)
        return;
      // A countdown frozen by suspend fires right after resume, which would
      // blank the freshly woken unlock screen under the user. Wall-clock time
      // exposes the gap: take a fresh run-up instead of blanking.
      if (Date.now() - armedAt > interval + 2000) {
        root.armBlankTimer(resumeMs);
        return;
      }
      // Only a password check in flight should hold the display up. The
      // fingerprint PAM stays armed for the whole lock, so gating on
      // `authenticating` here would keep the panel lit until unlock.
      if (root.lockRequested && !root.authenticatingPassword)
        root.runBlank();
    }
  }

  // Hyprland lights the panel for any key, but a bound key like volume never
  // reaches the lock surface, so nothing re-arms the blank and the lock stays
  // lit. Blank once input has been quiet for the run-up and no countdown is
  // pending, so the resume run-up is left alone.
  IdleMonitor {
    id: lockIdleMonitor
    enabled: root.lockRequested && root.blankTimerEnabled
    timeout: Math.max(1, root.blankAfterMs / 1000)
    respectInhibitors: false
    onIsIdleChanged: {
      if (isIdle && root.lockRequested && root.blankTimerEnabled && !root.authenticatingPassword && !idleBlankTimer.running)
        root.runBlank();
    }
  }

  Timer {
    id: sessionLockStabilizeTimer
    interval: 500
    repeat: false
    onTriggered: root.requestSessionLock()
  }

  Timer {
    id: pendingSessionLockTimer
    interval: 100
    repeat: true
    onTriggered: root.requestSessionLock()
  }

  Timer {
    id: strandedLockRetryTimer
    interval: 500
    repeat: true
    // Covers the compositor settling; screens coming back re-arm it.
    readonly property int budget: 20
    property int remaining: 20
    running: !root.strandedLockResolved && remaining > 0

    function rearm() {
      if (!root.strandedLockResolved)
        remaining = budget;
    }

    onTriggered: {
      remaining -= 1;
      root.checkStrandedLock();
    }
  }

  Connections {
    target: Quickshell
    function onScreensChanged() {
      var screens = root.realScreenCount();
      if (screens > root.knownScreenCount) {
        root.displayBlanked = false;
        root.resumeFingerprint();
        if (root.lockRequested)
          root.armBlankTimer();
      }
      root.knownScreenCount = screens;
      root.requestSessionLock();

      // A monitor still coming up has no workspace, so cannot answer yet.
      strandedLockRetryTimer.rearm();
      root.checkStrandedLock();
    }
  }

  onAuthenticatingPasswordChanged: {
    if (!lockRequested)
      return;
    if (authenticatingPassword)
      idleBlankTimer.stop();
    else
      armBlankTimer();
  }

  FileView {
    path: "/etc/pam.d/omarchy-lock-password"
    watchChanges: true
    printErrors: false
    onLoaded: root.passwordPamConfigured = true
    onLoadFailed: root.passwordPamConfigured = false
    onFileChanged: reload()
  }

  // No lock before PAM is known good. An answer from before then may be stale --
  // the failsafe can be cleared from a TTY -- so re-ask rather than act on it.
  onPasswordPamConfiguredChanged: {
    if (!passwordPamConfigured)
      return;
    strandedLock = false;
    strandedLockResolved = false;
    strandedLockRetryTimer.rearm();
    checkStrandedLock();
  }

  Component.onCompleted: {
    knownScreenCount = realScreenCount();
    refreshBackground();
    refreshFingerprintStatus();
    refreshUserInfo();
    checkStrandedLock();
  }

  ShellIpc {
    target: "lock"

    function lock(): string {
      if (!root.passwordPamConfigured)
        return "missing-pam";
      // omarchy-system-sleep-lock asks for the lock before every suspend.
      if (root.currentlyLocked())
        root.noteSleepRequested();
      if (!root.currentlyLocked() && !root.beginLock())
        return "failed";
      return "ok";
    }

    function isLocked(): string {
      return root.currentlyLocked() ? "true" : "false";
    }

    function status(): string {
      return JSON.stringify({
        locked: root.currentlyLocked(),
        requested: root.lockRequested,
        pending: root.pendingSessionLock,
        sessionLocked: sessionLock.locked,
        secure: sessionLock.secure,
        realScreens: root.realScreenCount(),
        passwordPam: root.passwordPamConfigured,
        fingerprint: root.fingerprintConfigured,
        fingerprintUnavailable: root.fingerprintUnavailable,
        authenticating: root.authenticating,
        configPath: lockConfig.path,
        veilEnabled: lockConfig.enabled,
        blankAfterSeconds: lockConfig.blankAfterSeconds,
        blankEnabled: root.blankTimerEnabled,
        lastEvent: root.lastEvent,
        lastEventAt: root.lastEventAt
      });
    }

    function preview(): string {
      root.refreshBackground();
      root.refreshFingerprintStatus();
      if (lockConfig.enabled)
        root.refreshUserInfo();
      root.previewVisible = true;
      return "ok";
    }

    function hidePreview(): string {
      root.previewVisible = false;
      return "ok";
    }
  }
}
