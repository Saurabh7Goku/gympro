/// General coaching notes per movement family, shown beside an exercise's own
/// steps. They are common gym cues, not medical advice or a form assessment.
class Coaching {
  const Coaching(this.cues, this.mistakes, this.breathing);
  final List<String> cues, mistakes;
  final String breathing;
}

const _lift = 'Breathe in on the way down, out as you push or pull through the hard part.';
const _pull = 'Breathe out as you pull, in as you return.';
const _raise = 'Breathe out as you lift, in as you lower.';
const _easy = 'Keep breathing slowly. Let each breath out take you a little further.';

const coaching = <String, Coaching>{
  'squat': Coaching(
    ['Feet about shoulder width, toes slightly out', 'Let knees travel in line with your toes', 'Keep your whole foot pressed into the floor'],
    ['Knees falling inward as you stand up', 'Heels lifting at the bottom', 'Rounding the lower back to reach more depth'], _lift),
  'lunge': Coaching(
    ['Take a step long enough to keep the front heel down', 'Lower straight down rather than lunging forward', 'Push through the front foot to stand'],
    ['Front knee caving inward', 'Back knee dropping hard onto the floor', 'Leaning on momentum between reps'], _lift),
  'hinge': Coaching(
    ['Push your hips back, not down', 'Keep the weight close to your legs', 'Finish tall with glutes tight, without leaning back'],
    ['Rounding the back as the weight leaves the floor', 'Letting the weight drift away from the body', 'Jerking the weight instead of building tension first'],
    'Take a breath and brace before each rep. Breathe out near the top.'),
  'thrust': Coaching(
    ['Keep shins upright at the top', 'Tuck your chin and keep ribs down', 'Pause and squeeze for a second at the top'],
    ['Arching the lower back to get higher', 'Feet too far away, which shifts work to the hamstrings', 'Bouncing out of the bottom'], _raise),
  'glute': Coaching(
    ['Move from the hip and keep your back still', 'Squeeze at the end of each rep', 'Use a slow return'],
    ['Swinging the leg', 'Twisting the hips open', 'Choosing a weight that shortens the movement'], _raise),
  'legpress': Coaching(
    ['Keep your lower back flat on the pad', 'Lower until knees are around 90 degrees', 'Push evenly through both feet'],
    ['Hips curling off the pad at the bottom', 'Locking the knees hard at the top', 'Knees collapsing inward'], _lift),
  'legext': Coaching(
    ['Line your knees up with the machine pivot', 'Pause briefly with legs straight', 'Lower for two to three seconds'],
    ['Kicking the weight up', 'Lifting off the seat', 'Letting the stack slam between reps'], _raise),
  'legcurl': Coaching(
    ['Keep hips pressed down', 'Curl as far as you can without lifting off', 'Control the way back'],
    ['Using the lower back to finish the rep', 'Dropping the weight quickly', 'Cutting the range short'], _pull),
  'calf': Coaching(
    ['Rise onto the ball of the foot', 'Pause at the top', 'Lower until you feel a stretch'],
    ['Bouncing at the bottom', 'Short half reps', 'Rolling onto the outside of the foot'], _raise),
  'hipside': Coaching(
    ['Sit tall and keep hips still', 'Move with control both ways', 'Pause where it is hardest'],
    ['Using momentum', 'Letting the weight snap back', 'Leaning to one side'], 'Breathe out on the effort, in as you return.'),
  'bench': Coaching(
    ['Pull shoulder blades back and down before you start', 'Keep wrists stacked over elbows', 'Keep both feet planted'],
    ['Elbows flaring straight out to the sides', 'Bouncing the weight off the chest', 'Hips lifting off the bench'], _lift),
  'pushup': Coaching(
    ['Hold one straight line from head to heels', 'Hands just outside shoulder width', 'Lower until your chest is close to the floor'],
    ['Hips sagging or piking up', 'Elbows flared wide', 'Head dropping before the chest'], _lift),
  'fly': Coaching(
    ['Keep a soft, fixed bend in the elbows', 'Open until you feel a stretch, not pain', 'Think of hugging a barrel'],
    ['Turning it into a press', 'Going too heavy and losing the arc', 'Letting shoulders roll forward'], 'Breathe in as you open, out as you close.'),
  'dip': Coaching(
    ['Start with shoulders down, away from your ears', 'Lower until upper arms are about level with the floor', 'Press up without swinging'],
    ['Dropping too deep too soon', 'Shrugging the shoulders', 'Kicking with the legs'], _lift),
  'row': Coaching(
    ['Lead with your elbows', 'Squeeze shoulder blades together at the end', 'Keep your torso still'],
    ['Swinging the body to move the weight', 'Shrugging toward the ears', 'Rounding the back'], _pull),
  'pulldown': Coaching(
    ['Pull shoulders down first, then bend the arms', 'Bring elbows toward your ribs', 'Return to nearly straight arms each rep'],
    ['Leaning far back to pull', 'Kicking or swinging', 'Stopping halfway down'], _pull),
  'pullover': Coaching(
    ['Keep ribs down and core tight', 'Hold the same small elbow bend throughout', 'Stop where the stretch is comfortable'],
    ['Arching the back to reach further', 'Bending the elbows more each rep', 'Rushing the stretch'], 'Breathe in as your arms go overhead, out as you pull back.'),
  'ohp': Coaching(
    ['Squeeze glutes and keep ribs down', 'Press in a straight line close to your face', 'Finish with the weight over the middle of your foot'],
    ['Leaning back to press', 'Elbows drifting far behind the weight', 'Using the knees unless it is a push press'], _lift),
  'raise': Coaching(
    ['Lift with the elbows, hands stay relaxed', 'Stop around shoulder height', 'Lower for two to three seconds'],
    ['Swinging the weight up', 'Shrugging into the neck', 'Going so heavy that the range shrinks'], _raise),
  'rear': Coaching(
    ['Move the upper arms, not the hands', 'Keep the neck long', 'Use a light weight and full control'],
    ['Letting the upper traps take over', 'Jerking the weight', 'Cutting the squeeze short'], _pull),
  'shrug': Coaching(
    ['Lift smoothly and stay tall', 'Hold the top for a second', 'Use a weight you can pause with'],
    ['Rolling the shoulders in circles', 'Pushing the head forward', 'Bouncing the weight'], _raise),
  'curl': Coaching(
    ['Keep elbows by your sides', 'Keep wrists straight', 'Lower all the way under control'],
    ['Swinging the hips', 'Elbows drifting forward', 'Dropping the weight on the way down'], 'Breathe out as you curl, in as you lower.'),
  'triceps': Coaching(
    ['Pin your upper arms in place', 'Straighten fully and squeeze', 'Let only the forearms move'],
    ['Elbows flaring out', 'Using the shoulders to push', 'Cutting the stretch short'], 'Breathe out as you straighten, in as you bend.'),
  'wrist': Coaching(
    ['Keep the forearms still so only the wrists move', 'Use a light weight and slow reps', 'Open the hand slightly at the bottom'],
    ['Lifting the forearms', 'Rushing the reps', 'Gripping so hard that the range shrinks'], 'Breathe normally and stay relaxed.'),
  'crunch': Coaching(
    ['Curl ribs toward hips', 'Keep a fist of space under the chin', 'Lower slowly'],
    ['Pulling on the neck', 'Using momentum to sit up', 'Holding your breath'], 'Breathe out as you curl up, in as you lower.'),
  'legraise': Coaching(
    ['Tilt your hips to lift, not just the legs', 'Lower only as far as your back stays in position', 'Move slowly'],
    ['Lower back arching', 'Swinging the legs', 'Dropping the legs'], _raise),
  'twist': Coaching(
    ['Turn from the ribs, not just the arms', 'Keep hips steady', 'Move evenly to both sides'],
    ['Rushing from side to side', 'Rounding the back', 'Using the arms to swing the weight'], 'Breathe out into each turn.'),
  'plank': Coaching(
    ['Squeeze glutes and pull ribs toward hips', 'Push the floor away', 'End the set when your hips start to drop'],
    ['Sagging hips', 'Hips too high', 'Holding your breath'], 'Take short, steady breaths while staying tight.'),
  'power': Coaching(
    ['Learn it light, ideally with a trainer watching', 'Drive with the legs; arms only guide', 'Keep the weight close to the body'],
    ['Pulling early with the arms', 'Catching with stiff legs', 'Adding weight before the movement is smooth'],
    'Brace before the lift and breathe out once the weight is caught.'),
  'jump': Coaching(
    ['Land softly with knees bent', 'Reset before each rep', 'Stop when your reps get slower'],
    ['Landing on stiff legs', 'Knees falling inward on landing', 'Doing high reps when tired'], 'Breathe out on the explosive part.'),
  'carry': Coaching(
    ['Stand tall with shoulders level', 'Take short, quick steps', 'Clear the path before you start'],
    ['Leaning to one side', 'Letting the weight pull the shoulders forward', 'Turning quickly under load'], 'Take short, steady breaths.'),
  'stretch': Coaching(
    ['Ease in until you feel a mild pull', 'Hold for 20 to 30 seconds', 'Repeat on both sides'],
    ['Bouncing', 'Pushing into pain', 'Holding your breath'], _easy),
  'roll': Coaching(
    ['Roll slowly, a few centimetres at a time', 'Pause on tight spots for 20 to 30 seconds', 'Support some weight with your hands or feet'],
    ['Rolling directly over joints or the lower back', 'Going too fast', 'Pressing through sharp pain'], _easy),
  'neck': Coaching(
    ['Use very light resistance', 'Move slowly through a small range', 'Stop if you feel dizzy'],
    ['Jerking the head', 'Using heavy resistance', 'Rolling the head in full circles'], 'Breathe normally.'),
  'cardio': Coaching(
    ['Start easy for five minutes', 'You should manage short sentences at a steady pace', 'Cool down before you stop'],
    ['Starting too fast', 'Leaning on the machine handles', 'Skipping the warm-up'], 'Breathe in a steady rhythm.'),
  'general': Coaching(
    ['Start light and learn the movement', 'Move with control both ways', 'Stop the set while your form is still good'],
    ['Using momentum', 'Adding weight too soon', 'Rushing the return'], _lift),
};
