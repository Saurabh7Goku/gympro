# Exercise technique animation review checklist

Every global exercise must have its own technique animation before publication. Reuse of another exercise's pose sequence is not acceptable unless a qualified reviewer confirms that the movement and cues are equivalent for the exact variation.

## Movement and coaching review

- A qualified strength and conditioning professional or appropriately credentialed exercise professional reviews the exact exercise variation, equipment, and intended range of motion. Record the reviewer identity, qualification, review date, and an HTTPS reference.
- Check setup, lowering or loading phase, transition or end position, and return phase. Use three to eight checkpoints that show the actual movement arc; a generic looping pose is not enough.
- Inspect the complete body chain and equipment in every checkpoint. Confirm joint positions, balance, contact points, equipment path, and left/right orientation are coherent for the chosen front or side view.
- Play at normal speed and half speed. Look for abrupt jumps, changing limb lengths, equipment teleporting, accidental joint reversals, and a loop that snaps at the final-to-first frame.
- Write one short cue for each phase. Cues must describe observable technique for this variation, not promise injury prevention or clinical safety.
- Check that common mistakes and cautions agree with the animation. Remove any cue that conflicts with a user's known limitation or implies that pain should be ignored.
- Confirm the coordinates stay inside the 0–1 canvas and that equipment strokes remain present and consistently ordered in every frame.

## Rights and publication review

- Record the animation's own attribution and an explicitly approved redistribution license. Accepted catalogue licenses are `CC BY-SA 3.0`, `CC BY-SA 4.0`, and `CC0 1.0`.
- Keep source and review evidence with the exercise record. A source repository or API response alone does not establish rights to its images, GIFs, or videos.
- Set `status` to `approved` only after both the movement review and rights review are complete. Imported candidates stay out of browsing and AI planning until then.
- Re-review after changing any pose, cue, equipment stroke, exercise variation, or license metadata.

The JSON schema and importer can validate record shape, required fields, coordinates, and declared license. They cannot prove a reviewer's credentials, determine whether a pose is biomechanically correct, or establish asset ownership; those decisions require documented human review.
