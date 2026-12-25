# Maintaining Solitaire

How to release a new version, and the rules that keep updates and saved games working.

## Releasing

1. Commit everything on `main` and push it.
2. Optionally, do a trial run. It does everything except upload to GitHub:

   ```sh
   scripts/release.sh 0.2 --dry-run
   ```

3. Make the release:

   ```sh
   scripts/release.sh 0.2
   ```

   The script runs the tests, builds and signs the app, has Apple notarize it, makes the `.dmg` and the update feed, and uploads both to GitHub as a draft.

4. Open the draft on the [releases page](https://github.com/deinman/mac-solitaire/releases). Download the `.dmg` from there, install it, and play a few moves.
5. Fill in what's new, and publish. Leave "Set as a pre-release" off and "Set as the latest release" on.

For the first release, also replace the line in the README that says there's no download yet.

Installed copies check about once a day, download the update in the background, and install it when the app quits.

You don't need to change the version in Xcode. The script sets it from the number you give it, and uses the number of commits as the build number. It works in `build/`, which isn't committed and can be deleted at any time.

### Debug symbols

For a real release, the script also saves the build's archive in `~/Library/Developer/Xcode/Archives`, where it shows up in Xcode under Window > Organizer. **Keep the archive for every version you publish.** It has the only copy of the debug symbols, and without them a crash report from that version can't be traced to a line of code. The archives are only on the Mac you released from, so make sure they're backed up. You can delete the ones for drafts you never published.

## Setup

You need to do this once on each Mac you release from.

1. **Developer ID certificate.** In Xcode, go to Settings > Accounts, select your team, and choose Manage Certificates. Click +, then Developer ID Application. Only the Account Holder can create one.
2. **Notarization sign-in.** Create an app-specific password at [account.apple.com](https://account.apple.com), then run this. It asks for the password and saves it in your keychain.

   ```sh
   xcrun notarytool store-credentials solitaire-notary --apple-id <your Apple Account email> --team-id <your team ID>
   ```

3. **GitHub.** Install the [`gh`](https://cli.github.com) command-line tool and run `gh auth login`.
4. **Update signing key.** It's already on the Mac it was created on, in the login keychain under the account `com.deinman.Solitaire`. To move it to another Mac, see [Backing up the signing key](#backing-up-the-signing-key).

### Backing up the signing key

The private key proves that updates came from you, and the only copy is in the keychain. After running the release script once, export the key with:

```sh
build/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_keys --account com.deinman.Solitaire -x solitaire-key.txt
```

Put the contents in a password manager, then delete the file. To import the key on another Mac, use `-f` instead of `-x`.

## Rules for releases

### Every time

- **Always use the script.** Every release needs an `appcast.xml`, because installed copies read it from whichever release is newest. If it's missing, update checks fail.
- **Never mark a release as a pre-release,** even at 0.x. GitHub leaves those out when it works out the latest release, so installed copies wouldn't see it.
- **Never replace or edit a `.dmg` after the script makes it.** The feed holds its signature, so a changed file is rejected.
- **To fix a bad release, publish a newer version.** Deleting it stops more people from getting it, but copies that already updated won't go back.

### Don't change these

They're built into every installed copy, or used to find its data.

| | Why |
| --- | --- |
| Bundle ID (`com.deinman.Solitaire`) | Saved games and settings are stored under it. |
| Repository name, owner, and public visibility | The feed address points here, and downloads have to work without signing in. |
| Update signing key | Installed copies only accept updates signed with it. |
| Commit history on `main` | The build number is the number of commits. If it goes down, the update isn't offered. |

If the feed ever has to move, first publish one more release here with the new address in it, and leave this repository up until everyone has updated.

### Think twice about these

- **The minimum macOS version.** Raising it cuts off updates for anyone on an older version. It's currently macOS 27.
- **The developer team.** Changing the Developer ID and the update key in the same release can leave installed copies unable to verify the update. Never change both at once.
- **Developer Program membership.** If it lapses, you can't sign or notarize new releases.

## Rules for the code

### Saved games and settings

- **The saved game is `Game` encoded as JSON.** Renaming or removing a stored property in `Game` or any type it contains, such as `Board` or `Options`, or adding a required one, can make older saves unreadable. The app then deals a new game without warning, and renames the old save to `Unreadable Game.json` in the same folder. A later version doesn't pick it up by itself, so a fix has to load it, or the player has to rename it back to `Current Game.json` while the app is closed.
- **Card IDs and the raw values of `Suit`, `Rank`, `DrawMode`, `Scoring`, and `CardBackStyle` are saved too.** Add new ones if you need to, but don't change existing ones. The same goes for the names in `DefaultsKey`.
- **Don't change the shuffle.** A seed should always produce the same deal.
- **If a test in `SavedGameTests` fails, fix the code, not the save.** The files in `Saves` stand in for games saved by each version, so a failure means people would lose their games. When you change what's saved, add a new file from that version and keep the old ones.

- **Keep the separate bundle ID for Debug builds** (`com.deinman.Solitaire.debug`). Without it, they share a saved game and settings with the installed app. Previews should use `GameModel(game:)`, which never saves.

### Windows

- **Closing the game window has to quit the app, even with Settings open.** Otherwise the app can quit later without a game window, and macOS then keeps launching it with no window at all. Check this again if you add another window.
- **Use `appearsActive`, not `scenePhase`, to tell whether the app is in front.** On the Mac, `scenePhase` stays active when you switch to another app, so the clock would keep running.

### Signing

- **The hardened runtime is off in Debug builds.** They're signed without a team, so it would refuse to load Sparkle. Release builds need it on for notarization.
- **Keep the `-spks` and `-spki` entries in the entitlements.** Sparkle needs them to install updates from a sandboxed app.
- **Keep `SPARKLE_FEED_URL` blank in the project.** The release script fills it in, so copies built from source don't replace themselves with a release.

### Sparkle

- **When you update Sparkle, copy its `LICENSE` over `Solitaire/Sparkle License.txt`.** Its terms require the notices to ship with the app.

### Art

- **Only use original art.** Microsoft's card designs are copyrighted.
