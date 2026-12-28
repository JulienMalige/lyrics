# Changelog

The top section is the next TestFlight build's "What to Test" note (`node scripts/testflight.mjs <build>`).

## 1.0, the first build

DriveVerse as it is (its name and icon too), to check that it works on your iPhone and in your car before anything
changes.

1. Open it and allow Apple Music.
2. iPhone Settings › Apps › DriveVerse › Live Activities: turn on More Frequent Updates, or the lyrics freeze after about
   a minute with the phone locked.
3. Play a song in Apple Music, then turn on Drive Mode and allow the location (that is what keeps the lyrics moving in
   the background; positions are thrown away at once).
4. Lock the iPhone: the lyrics should follow the song on the Lock Screen.
5. In the car: the same lyrics should show on the CarPlay Dashboard.

Spotify is not set up: its row in the app says so. The dashboard widget with the play, pause and next buttons comes in a
later build.
