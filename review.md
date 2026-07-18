## review-1
1. On swicthing keyboar, momentarily show the keyboard name "Overlay" on the space bar, similar to the behaviour of other existing keyboards
   - ✅ Done — PR #1: https://github.com/birjoossh/Overlay/pull/1 (KeyboardKit `Keyboard.SpaceContent`: shows "Overlay" ~1s on keyboard appearance, fades to standard space)
2. Other keyboard auto suggest words on the top but for Overlay its blank. NOte auto suggetsion feature should mimic the existing stock keybaord as we are simply enhancing and not repalcing the existing behaviour.
   - ✅ Done — PR #2: https://github.com/birjoossh/Overlay/pull/2 (UITextChecker system-dictionary corrections + completions as untagged chips after pack chips; works even without Full Access)