# AgentCat

**The cat is watching your agents.**

A small cat that floats above every window on your Mac and acts out what Claude Code and Codex
are doing.

![An orange tabby and a tuxedo cat thinking, coding, testing, reading, asking for attention, celebrating, sleeping and hiding in a box](assets/agentcat.gif)

| State | When | The cat |
|---|---|---|
| Needs you | Permission request, question, or a turn that failed | Waves, hops and pleads under a red "!". Left waiting a minute, it gets angry: arms crossed, red in the face, meowing at you until you answer |
| Testing | `swift test`, `flutter test`, `pytest`, `npm test`… | Goggles and a bubbling flask, or a hunt for bugs |
| Coding | File edits, builds and other commands | Types, sips coffee, peers at its laptop |
| Reading | Reading, searching, web pages, `git status`, `rg`… | Glasses and a book |
| Thinking | Prompt sent, or between tools | Taps its chin, scratches its head, has an idea |
| Done | Turn finished | Confetti and a little dance |
| Sleeping | Nothing running | Dreams of fish |

Every 1–3 minutes of sleep it wakes up to do something, each in turn but in random order: stretch, groom, eat, chase a butterfly,
play with yarn, climb a tree (and get stuck), run around, stretch out on the floor, scratch its
post, knock the coffee off the table (and walk away from the mess), look around or hide in a box.

It isn't always cheerful, either. Every few minutes it may turn grumpy, bored, sad or angry for a
little while, whatever it's doing.

From December 20 to 31 it wears a Santa hat in falling snow, beside a little Christmas tree. From
January 1 to 3 it wears a party hat under fireworks, beside a sign with the new year. On August 8,
International Cat Day, it gets a crown and a fish cake, and from October 25 to 31 a witch's hat,
pumpkins and bats. To skip them all, turn off **Holiday Themes** in the cat's menu, which is there on
those days.

It keeps Lunar New Year and the Mid-Autumn Festival too, once you pick **Chinese** or **Vietnamese** under
**Lunar Festivals** in the menu. From ten days before to the tenth day of the new year it wears a silk cap or
a nón lá by a tree in blossom, beside a sign with a wish. In the week up to the Mid-Autumn full moon it wears
rabbit ears, with a lantern and mooncakes.

With several sessions, the cat shows the most important one: needs you, then the latest working
session, then done. A badge counts the busy sessions.

## Install

Needs macOS 15 or later, on Apple silicon or Intel.

```sh
curl -fsSL https://github.com/dquangit/agentcat/releases/latest/download/AgentCat.tar.gz | tar -xz
cd AgentCat
./install.sh   # copies the cat to ~/Applications and starts it
```

Then connect your agents:

1. Right-click the cat and choose **Start Observing Agents**. This adds hooks to Claude Code and Codex, and
   backs up their settings first.
2. In Codex, run `/hooks` once and trust the new hooks. Codex skips them until you do.
3. If a session that was already open doesn't show up in the cat's menu, restart it.

To update, run the same install commands again. Agents that are already connected stay connected.

The app isn't notarized by Apple, so macOS blocks it if you download it with a browser. Use the
commands above, or build it yourself.

### From source

Needs Xcode.

```sh
scripts/build-app.sh   # builds, installs to ~/Applications and starts the cat
```

Then choose **Start Observing Agents** in the cat's menu, as above.

`scripts/package.sh` makes the release download. The version number is in `VERSION`.

## Use

- **Drag** to move the cat. **Hover** to see the project and state.
- **Click** a sleeping cat and it wakes up to tell you not to touch it, then goes back to sleep.
  Click a waving cat to dismiss the alert.
- **Click it five times in a row**, quickly, and it loses its temper: it growls and claws at your screen.
  Keep clicking after the third time and it runs away for a minute, unless an agent needs you.
- **Right-click**, or use the paw in the menu bar, for the list of sessions and all the settings below.
- **Start Observing Agents** and **Stop Observing Agents** connect and disconnect Claude Code and Codex. If you
  set `CLAUDE_CONFIG_DIR` or `CODEX_HOME` in your shell, the menu can't see it: from that shell, run
  `install-hooks.sh` or `uninstall-hooks.sh` in `~/Applications/AgentCat.app/Contents/Resources` instead.
- **Hide Cat**, **Size** and **Launch at Login** do what they say.
- **Cat** switches between the orange tabby, the tuxedo and the calico. New coats go in
  `Sources/AgentCat/Coat.swift`.

`scripts/demo.sh` plays every animation on a loop.

## How it works

```
hook → ~/.agentcat/bin/agentcat-hook → ~/.agentcat/cat.sock → AgentCat.app
```

The helper reads the hook's JSON, works out the activity and sends only that, plus the session id,
project folder name and process id. Prompts, commands and file contents never leave the helper. It
prints nothing, never waits and always exits 0, so it can't block an agent. If the app isn't
running, events are dropped.

- `Sources/AgentCatCore`: event parsing, command classification, session state (tested)
- `Sources/agentcat-hook`: the helper
- `scripts/install-hooks.sh` and `scripts/uninstall-hooks.sh`: edit the agents' settings. They are copied into the
  app, and the menu runs them.
- `Sources/AgentCat`: the window and the cat. Poses are functions of time in `Poses.swift`.
  Asleep, the cat switches from live drawing to a saved loop (`SleepFlipbook.swift`) that macOS
  plays by itself, so it uses almost no power.

```sh
xcrun swift test                                             # unit tests
xcrun swift run AgentCat --snapshots /some/existing/folder   # contact sheets of every pose; add --tuxedo, --calico, --dark, --christmas, --new-year, --cat-day, --halloween, --lunar vietnamese, --mid-autumn vietnamese or --emotion sad
xcrun swift run AgentCat --gif assets/agentcat.gif           # the animation above
scripts/make-icon.sh                                         # the app icon, from the cats' artwork
```

A debug build (`xcrun swift run AgentCat`), or the app started with `--dev`, adds **Preview** to
the cat's menu: pick any state or idle action to play it, and **Live** to follow the agents
again. It can also show any season, whatever the date. Give a dev cat its own socket, `AGENTCAT_SOCKET=/tmp/dev.sock xcrun swift run AgentCat`,
or it takes the agents' events away from your installed cat. **Start Observing Agents** is greyed out under
`swift run`, because only the built app contains the hook scripts.

Use `xcrun swift`, so that Xcode's toolchain is used even if another Swift comes first on your `PATH`.

## Known limits

- Neither agent reports when you *approve* a permission. After you approve a long command, the cat
  keeps waving until it finishes or you click the cat.
- The cat can't appear on the lock screen.

## Uninstall

Choose **Stop Observing Agents** in the cat's menu. It removes only AgentCat's hooks; backups stay next to the
originals. Then quit the cat and delete `~/Applications/AgentCat.app` and `~/.agentcat`.

## License

[MIT with the Commons Clause](LICENSE): you may use, change and share AgentCat for free, including
at work, but you may not sell it, or sell a product or service whose value comes mainly from it.

Version 1.0.0 and earlier commits were released under the plain MIT License.

## The real cats

They were watching me long before AgentCat was watching any agents.

<img src="assets/real-cats.jpg" alt="Two cats sitting on a desk and staring at the camera: a calico on the left and a tuxedo on the right" width="420">
