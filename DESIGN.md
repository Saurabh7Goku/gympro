# Design

The phone app and the browser share every screen's content and behaviour. They look different on purpose.

## Phone

Two looks, set in `lib/theme/app_theme.dart`:

- **Light**: purple with yellow, playful tiles. Unbounded for headings, Manrope for text.
- **Dark**: near-black with red and full-width photos. Teko for headings, Hind for text.

## Browser

Built on the colours of gym plates: 25 kg red `#E3241B`, 20 kg blue `#1C4BE0`, 15 kg yellow `#FFC800`, 10 kg green `#0B8F50`, with ink `#0E1230` and chalk `#EEF1F6`. Anybody, a typeface that stretches from narrow to wide, for headings. Hanken Grotesk for text.

- Each section has its own plate colour and lift. `lib/web/shell.dart` holds the list.
- A new section opens as a plate rolling out of the menu, and its title widens as it arrives.
- Details slide in from the right, so the list stays in view. Training pages take the whole window.
- Ctrl K finds a member, an exercise or an action. Escape goes back.
- Figures in the exercise library do their exercise while the mouse is over them.
- Under 760 pixels wide, the browser uses the phone layout with the plate colours.

## The front page

`site/src/rig.js` describes the lifts and `site/src/stage.js` draws them with three.js. The scroll position drives one continuous movement, so each lift leads into the next. The page draws fewer pixels on slow machines. Browsers without 3D show a still of each lift.

## Rules for both

- Sentence case, plain words, and buttons that say what they do.
- Touch targets of at least 44 pixels, visible keyboard focus, and no meaning carried by colour alone.
- Text can grow to 160% without breaking a layout. The tests check this.
- With "reduce motion" turned on, nothing moves by itself.
