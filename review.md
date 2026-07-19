## review-1
1. On swicthing keyboar, momentarily show the keyboard name "Overlay" on the space bar, similar to the behaviour of other existing keyboards
   - ✅ Done — PR #1: https://github.com/birjoossh/Overlay/pull/1 (KeyboardKit `Keyboard.SpaceContent`: shows "Overlay" ~1s on keyboard appearance, fades to standard space)
2. Other keyboard auto suggest words on the top but for Overlay its blank. NOte auto suggetsion feature should mimic the existing stock keybaord as we are simply enhancing and not repalcing the existing behaviour.
   - ✅ Done — PR #2: https://github.com/birjoossh/Overlay/pull/2 (UITextChecker system-dictionary corrections + completions as untagged chips after pack chips; works even without Full Access)

## review-2
1. 1.1 is still not done. I see "space" string on the overlay keyboard space key. Expectaion is when the user switch to overlay keyboard, teh space key should momentarily show "Overlay" for 2-3 seconds before changing it to "space"
   - ✅ Done — PR #3: https://github.com/birjoossh/Overlay/pull/3 (own space content driven by a per-appearance deadline: "Overlay" shows 3s on every keyboard switch, then fades to the standard space)
2. emoji keyt is missing in Overlay keyboard but the stock keyboard has it.
   - ✅ Done — PR #5: https://github.com/birjoossh/Overlay/pull/5 (custom emoji board — open-source KeyboardKit ships none — plus a layout decorator so the emoji key shows next to the globe key)
3. On pressing shift key to change to lowercase keys on Overlay Keyboard, teh key font and looks is very different.
   - ✅ Done — PR #6: https://github.com/birjoossh/Overlay/pull/6 (KeyboardKit thins lowercase keys to a light font weight; stock uses regular — style service now forces regular so both cases match stock)
4. 1.2 is still not done. When the user switch to Overlay keyboard, the auto suggestion is completely blank while in the stock keyboard it suggest words of the system langauge aka. English.
   - ✅ Done — PR #4: https://github.com/birjoossh/Overlay/pull/4 (stock-like starter predictions "I / The / I'm" when no word is in progress, so the strip is never blank on keyboard switch)
