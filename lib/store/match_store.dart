import 'dart:async';

import 'package:THAKUR_DIGITAL_SCOREBOARD/store/config_store.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

class MatchStore with ChangeNotifier {
  int teamAScore = 0;
  int teamBScore = 0;
  int teamAFouls = 0;
  int teamBFouls = 0;
  int playerAId = 0;
  int playerBId = 0;

  // ConfigStore configStore = ConfigStore();
  // NEW: Player status lists
  // Default to `true` so player icons show green by default.
  List<bool> teamAPlayerStatuses = List.generate(7, (_) => true);
  List<bool> teamBPlayerStatuses = List.generate(7, (_) => true);
  void togglePlayer(bool isTeamA, int index) {
    if (isTeamA) {
      teamAPlayerStatuses[index] = !teamAPlayerStatuses[index];
    } else {
      teamBPlayerStatuses[index] = !teamBPlayerStatuses[index];
    }
    notifyListeners();
  }

  late Duration matchDuration = Duration(minutes: ConfigStore().matchMinutes);
  late Duration matchRemaining;
  late Duration raidDuration = Duration(minutes: ConfigStore().raidSeconds);
  late Duration raidRemaining;
  // Duration matchDuration = ;
  final ConfigStore configStore;

  MatchStore(this.configStore) {
    // Initialize using configStore
    print(ConfigStore().matchMinutes.toString() +
        "123 minutes set in match store");
    this.matchDuration = Duration(minutes: configStore.matchMinutes);
    matchRemaining = matchDuration;
    this.raidDuration = Duration(seconds: configStore.raidSeconds);
    raidRemaining = raidDuration;
  }
  final _timerBeepPlayer = AudioPlayer();

  // Duration matchDuration = const Duration(minutes: configStore.matchMinutes);
  // Duration raidDuration = const Duration(seconds: 30);
  // Duration raidDuration = Duration(minutes: ConfigStore().raidSeconds);

  Timer? _matchTimer;
  Timer? _raidTimer;

  bool isMatchRunning = false;
  bool isRaidRunning = false;

  bool _startSoundPlayed = false;
  bool _twoMinuteSoundPlayed = false;
  bool _oneMinuteSoundPlayed = false;
  final AudioPlayer _matchCuePlayer = AudioPlayer();

  // Duration matchRemaining = const Duration(minutes: configStore.matchMinutes);
  // Duration raidRemaining = const Duration(seconds: 30);

  // Play a unique beep sound for timers
  // void _playTimerBeep() async {
  //   // You must place your sound files in assets/sounds/shortbeep.mp3
  //   // and declare the assets folder in pubspec.yaml
  //   await _timerBeepPlayer.play(AssetSource('sounds/tensec.mp3'));
  // }
  void _playTensecSound() async {
    // You must place your sound files in assets/sounds/shortbeep.mp3
    // and declare the assets folder in pubspec.yaml
    // stop any currently playing beep before starting a new one
    try {
      await _timerBeepPlayer.stop();
    } catch (_) {}
    await _timerBeepPlayer.play(AssetSource('sounds/tensec.mp3'));
  }
  // void _timeOverSound() async {
  //   await _timerBeepPlayer.play(AssetSource('sounds/timeover.mp3'));
  // }

  // void _playTimerBuzzer() async {
  //   // You must place your sound files in assets/sounds/shortbeep.mp3
  //   // and declare the assets folder in pubspec.yaml
  //   await _timerBeepPlayer.play(AssetSource('sounds/buzzer.mp3'));
  // }

  // void _playHalfTimerSound() async {
  //   // You must place your sound files in assets/sounds/shortbeep.mp3
  //   // and declare the assets folder in pubspec.yaml
  //   await _timerBeepPlayer.play(AssetSource('sounds/halftime.mp3'));
  // }

  // void _playStartTimerSound() async {
  //   // You must place your sound files in assets/sounds/shortbeep.mp3
  //   // and declare the assets folder in pubspec.yaml
  //   await _timerBeepPlayer.play(AssetSource('sounds/matchstart.mp3'));
  // }

  Future<void> _playMatchCue(String fileName) async {
    await _matchCuePlayer.stop();
    await _matchCuePlayer.play(AssetSource('sounds/$fileName'));
  }

  void _startMatchCountdown() {
    if (_matchTimer != null || matchRemaining.inSeconds <= 0) return;

    isMatchRunning = true;
    if (!_startSoundPlayed) {
      _startSoundPlayed = true;
      unawaited(_playMatchCue('matchstart.mp3'));
    }

    _matchTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (matchRemaining.inSeconds <= 0) {
        timer.cancel();
        _matchTimer = null;
        isMatchRunning = false;
        notifyListeners();
        return;
      }

      matchRemaining -= const Duration(seconds: 1);
      final remainingSeconds = matchRemaining.inSeconds;
      if (remainingSeconds == 2 * 60 && !_twoMinuteSoundPlayed) {
        _twoMinuteSoundPlayed = true;
        unawaited(_playMatchCue('2min.mp3'));
      } else if (remainingSeconds == 60 && !_oneMinuteSoundPlayed) {
        _oneMinuteSoundPlayed = true;
        unawaited(_playMatchCue('1min.mp3'));
      }

      if (remainingSeconds == 0) {
        timer.cancel();
        _matchTimer = null;
        isMatchRunning = false;
      }
      notifyListeners();
    });
  }

  void swapSides() {
    final tempScore = teamAScore;
    teamAScore = teamBScore;
    teamBScore = tempScore;

    final tempFouls = teamAFouls;
    teamAFouls = teamBFouls;
    teamBFouls = tempFouls;

    final tempName = configStore.teamA;
    configStore.teamA = configStore.teamB;
    configStore.teamB = tempName;

    // Lists
    final tmpList = teamAPlayerStatuses;
    teamAPlayerStatuses = teamBPlayerStatuses;
    teamBPlayerStatuses = tmpList;
    // swap color change
    // If any team has all players toggled off (red), turn them all on (green).
    if (teamAPlayerStatuses.isNotEmpty &&
        teamAPlayerStatuses.every((v) => v == false)) {
      teamAPlayerStatuses =
          List.generate(teamAPlayerStatuses.length, (_) => true);
    }
    if (teamBPlayerStatuses.isNotEmpty &&
        teamBPlayerStatuses.every((v) => v == false)) {
      teamBPlayerStatuses =
          List.generate(teamBPlayerStatuses.length, (_) => true);
    }

    notifyListeners();
  }

  void startMatch(int matchMinutes) {
    if (_matchTimer != null) return;
    matchDuration = Duration(minutes: matchMinutes);
    matchRemaining = matchDuration;
    _startSoundPlayed = false;
    _twoMinuteSoundPlayed = false;
    _oneMinuteSoundPlayed = false;
    _startMatchCountdown();
    notifyListeners();
  }

  void pauseAndPlay() {
    if (isMatchRunning) {
      _matchTimer?.cancel();
      _matchTimer = null;
      isMatchRunning = false;
      // stop any timer-related beep audio when pausing
      try {
        _timerBeepPlayer.stop();
      } catch (_) {}
      notifyListeners();
    } else {
      _startMatchCountdown();
      notifyListeners();
    }
  }

  void stopMatch() {
    _matchTimer?.cancel();
    _matchTimer = null;
    isMatchRunning = false;
    notifyListeners();
  }

// void resetMatch() {
//     stopMatch();
//     matchRemaining = matchDuration;
//     _startSoundPlayed = false;
//     _twoMinuteSoundPlayed = false;
//     _oneMinuteSoundPlayed = false;
//     unawaited(_matchCuePlayer.stop());
//     unawaited(_timerBeepPlayer.stop());
//     notifyListeners();
//   }
  void resetMatch() {
    stopMatch();
    matchRemaining = matchDuration;
    _startSoundPlayed = false;
    _twoMinuteSoundPlayed = false;
    _oneMinuteSoundPlayed = false;
    unawaited(_matchCuePlayer.stop());
    unawaited(_timerBeepPlayer.stop());
    notifyListeners();
  }

  // Updated `startRaid` with sound logic and duration parameter
  void startRaid(int raidSeconds) {
    print(raidSeconds.toString() + " raidraidSeconds");
    if (_raidTimer != null) return;
    isRaidRunning = true;
    raidDuration = Duration(seconds: raidSeconds);
    raidRemaining = raidDuration;
    _raidTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (raidRemaining.inSeconds <= 0) {
        stopRaid();
      } else {
        raidRemaining = raidRemaining - const Duration(seconds: 1);

        // Sound logic for Raid Timer
        // if (raidRemaining.inSeconds <= 10 && raidRemaining.inSeconds > 0) {
        //   _playTimerBeep(); // Last 10 seconds, 1 beep every second
        // }
        // if (raidRemaining.inSeconds == 0) {
        //   _playTimerBuzzer(); // Raid over beep
        // }

        notifyListeners();
      }
    });
  }

  void pauseAndPlayRaid() {
    if (isRaidRunning) {
      _raidTimer?.cancel();
      isRaidRunning = false;
      // // stop any timer-related beep audio when pausing raid
      // try {
      //   _timerBeepPlayer.stop();
      // } catch (_) {}
      notifyListeners();
    } else {
      _raidTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (raidRemaining.inSeconds <= 0) {
          stopRaid();
        } else {
          raidRemaining = raidRemaining - const Duration(seconds: 1);

          // Sound logic for Raid Timer
          // if (raidRemaining.inSeconds <= 10 && raidRemaining.inSeconds > 0) {
          //   _playTimerBeep(); // Last 10 seconds, 1 beep every second
          // }
          if (raidRemaining.inSeconds == 11 && raidRemaining.inSeconds > 0) {
            _playTensecSound(); // Last 10 seconds, 1 beep every second
          }
          // if (raidRemaining.inSeconds == 0) {
          //   _playTimerBuzzer(); // Raid over beep
          // }

          notifyListeners();
        }
      });
      isRaidRunning = true;
    }
  }

  void stopRaid() {
    _raidTimer?.cancel();
    _raidTimer = null;
    isRaidRunning = false;
    raidRemaining = raidDuration;
    // stop any timer-related beep audio when stopping raid
    try {
      _timerBeepPlayer.stop();
    } catch (_) {}
    notifyListeners();
  }

  void resetRaid() {
    stopRaid();
    raidRemaining = raidDuration;
    // ensure beep player is stopped on reset
    try {
      _timerBeepPlayer.stop();
    } catch (_) {}
    notifyListeners();
  }

  void incrementScoreA() {
    teamAScore++;
    notifyListeners();
  }

  void decrementScoreA() {
    if (teamAScore > 0) teamAScore--;
    notifyListeners();
  }

  void incrementScoreB() {
    teamBScore++;
    notifyListeners();
  }

  void decrementScoreB() {
    if (teamBScore > 0) teamBScore--;
    notifyListeners();
  }

  void recordFoulA() {
    teamAFouls++;
    notifyListeners();
  }

  void recordFoulB() {
    teamBFouls++;
    notifyListeners();
  }

  int nextTeamAPlayer = 0;
  int nextTeamBPlayer = 0;

  // void nextOutTeamA() {
  //   if (nextTeamAPlayer < teamAPlayerStatuses.length) {
  //     teamAPlayerStatuses[nextTeamAPlayer] = false;
  //     nextTeamAPlayer++;
  //     notifyListeners();
  //   }
  // }

  void outNextPlayerA() {
    final idx = teamAPlayerStatuses.indexOf(true);

    if (idx != -1) {
      teamAPlayerStatuses[idx] = false;
      notifyListeners();
    }
  }

  void inNextPlayerA() {
    final idx = teamAPlayerStatuses.lastIndexOf(false);

    if (idx != -1) {
      teamAPlayerStatuses[idx] = true;
      notifyListeners();
    }
  }

  void outNextPlayerB() {
    final idx = teamBPlayerStatuses.indexOf(true);

    if (idx != -1) {
      teamBPlayerStatuses[idx] = false;
      notifyListeners();
    }
  }

  void inNextPlayerB() {
    final idx = teamBPlayerStatuses.lastIndexOf(false);

    if (idx != -1) {
      teamBPlayerStatuses[idx] = true;
      notifyListeners();
    }
  }
  // void nextOutTeamB() {
  //   if (nextTeamBPlayer < teamBPlayerStatuses.length) {
  //     teamBPlayerStatuses[nextTeamBPlayer] = false;
  //     nextTeamBPlayer++;
  //     notifyListeners();
  //   }
  // }

  void back(BuildContext context) {
    Navigator.pop(context);
    resetAll();
  }

  @override
  void dispose() {
    _matchTimer?.cancel();
    _raidTimer?.cancel();
    unawaited(_matchCuePlayer.dispose());
    unawaited(_timerBeepPlayer.dispose());
    super.dispose();
  }

  void resetAll() {
    stopMatch();
    stopRaid();
    teamAScore = 0;
    teamBScore = 0;
    teamAFouls = 0;
    teamBFouls = 0;
    matchRemaining = matchDuration;
    raidRemaining = raidDuration;
    _startSoundPlayed = false;
    _twoMinuteSoundPlayed = false;
    _oneMinuteSoundPlayed = false;
    unawaited(_matchCuePlayer.stop());
    notifyListeners();
  }
}
