# The Maximizer

![The Maximizer card, with the app icon: two white arrows pointing out to opposite corners on a dark grey rounded square](media/social-preview.png)

A macOS menubar app that keeps maximized windows maximized when a display is connected, disconnected or changes resolution.

## Heads-up

I didn't write this code, and I haven't reviewed it. It was written entirely by an AI coding agent, to solve one very specific problem in my own setup. It works for me, but that's the only guarantee I can give, so read it before you run it.

I'm sharing it because it might be useful to someone else, and putting useful things online is still something I care about.

Since it's built around my own needs, I may not merge pull requests, especially ones that take it in a different direction. Suggestions and issues are still welcome: if something is broken or there's a better way to do it, I'd like to know. And if you need it to work differently, fork it and make it yours.

## How it works

When the displays change, macOS shrinks or moves your windows to fit the new setup. The Maximizer remembers which windows were maximized before the change, and maximizes them again on the screen they ended up on.

- macOS has no maximized state, so a window counts as maximized when it fills its screen up to the menubar and the Dock, however it got there.
- Each edge can be up to 40 points off, for apps that resize in steps, like Terminal.
- Minimized and full screen windows are left alone.
- Windows are maximized again 1 second after the change, then once more at 2.5 seconds for apps that were still animating.

## Requirements

macOS 13 or later.

## Install

```zsh
brew trust --cask fharper/tap/the-maximizer
brew install fharper/tap/the-maximizer
```

The Maximizer isn't notarized, so macOS blocks its first launch. To allow it, open System Settings > Privacy & Security and click Open Anyway.

To build it from source instead, see [Build](#build).

## Build

Building needs the Xcode Command Line Tools (`xcode-select --install`), for `swift` and `swiftc`.

```zsh
git clone https://github.com/fharper/the-maximizer.git
cd the-maximizer
./build.sh
```

The app lands in `build/The Maximizer.app`, as a test build named The Maximizer Dev with its own bundle ID, so it never mixes its settings with an installed copy. To build the real app, run `./build.sh --release`. It's signed with the first code signing identity in your keychain, or ad-hoc if you have none.

The app icon is `AppIcon.icns`, drawn by `make-icon.swift`. To redraw it, delete `AppIcon.icns` and build again.

## Permission

On first launch, macOS asks to allow The Maximizer in System Settings > Privacy & Security > Accessibility. It needs that to read and set the position and size of other apps' windows, and nothing gets resized without it.

The permission is tied to the signing identity: it survives a rebuild signed with the same identity, while an ad-hoc build has to be allowed again each time.

## Menu

- Enabled: on by default, turn it off to leave windows as macOS puts them
- Launch at Login
- Refit Now: maximizes the windows of the last display change again
- Quit The Maximizer
