# Changelog

The top section is the next TestFlight build's "What to Test" note (`node scripts/testflight.mjs <build>`).

## 1.0, the CarPlay widget

A small widget with the line being sung, as large as it fits, and play, pause and next buttons for Apple Music. The next
line shows under it when there is room. The Live Activity on the CarPlay Dashboard has the same larger text.

1. Add it for your car: iPhone Settings › General › CarPlay › your car › Widgets, then Lyrics.
2. In the car, turn on Drive Mode and play a song. The widgets are on the page left of the CarPlay Dashboard: swipe
   right to get there.
3. Tap pause, play and next with the iPhone locked: do they work?
4. Let two or three songs go by: does the widget follow each new song?
5. If it falls behind, open the app › Settings › CarPlay widget and send a screenshot of the two times.

It also works on the iPhone's Home Screen, to try it before the drive.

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

Spotify is not set up: its row in the app says so.
