# Unreal Flutter

A collection of animated, interactive UI designs built in Flutter, with
hand-coded animations and micro-interactions. Each design is recorded on a
phone and shared one at a time.

## Run

```bash
fvm flutter pub get
fvm flutter run --release
```

Tap ▶ on a gallery tile to loop that design's scripted showcase, ready for the
phone's screen recorder.

## Layout

```
lib/core/                 gallery, showcase driver, shared motion and widgets
lib/designs/<name>/       one folder per design
assets/designs/<slug>/    that design's images, fonts, animations
```
