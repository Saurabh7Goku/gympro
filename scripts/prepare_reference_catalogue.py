"""Normalize the public-domain reference dataset; no review claims or animations."""
import json
from pathlib import Path

source = json.loads(Path('build/exercise-source.json').read_text(encoding='utf-8'))
items = []
for exercise in source:
    instructions = [step.strip() for step in exercise.get('instructions', []) if step.strip()]
    if len(instructions) < 2:
        continue
    name = exercise['name']
    equipment = exercise.get('equipment')
    required = [] if equipment in [None, 'body only'] else [equipment]
    if any(word in name.lower() for word in ['chin-up', 'pullup', 'pull-up']):
        required = ['pullup_bar']
    if 'bench' in (name + ' ' + ' '.join(instructions)).lower() or 'incline' in name.lower() or 'decline' in name.lower():
        required = list(set(required + ['bench']))
    muscles = exercise.get('primaryMuscles', [])
    primary = muscles[0] if muscles else 'full_body'
    primary = {'abdominals': 'core', 'quadriceps': 'quads', 'middle back': 'back', 'lats': 'back', 'lower back': 'back'}.get(primary, primary)
    items.append({
        'id': exercise['id'], 'name': name, 'aliases': [],
        'primaryMuscle': primary, 'secondaryMuscles': exercise.get('secondaryMuscles', []),
        'equipment': sorted(required), 'difficulty': exercise.get('level', 'beginner'),
        'movementPattern': exercise.get('mechanic') or 'other',
        'category': exercise.get('category'),
        'trackingType': 'time' if exercise['id'] == 'Plank' else ('reps_only' if not required else 'weight_reps'),
        'instructions': instructions, 'commonMistakes': [], 'tips': [], 'cautions': [], 'alternatives': [],
        'source': 'https://github.com/yuhonas/free-exercise-db', 'license': 'Unlicense',
        'attribution': 'free-exercise-db contributors', 'qualityReviewed': False,
        'contentType': 'public_domain_reference',
    })
bundle = {'schemaVersion': 1, 'catalogueVersion': 'reference-2026-10-20',
          'provenance': 'Public-domain exercise reference data. No qualified-human technique review or animation approval is claimed.',
          'exercises': items}
Path('assets/exercises/catalogue.v1.json').write_text(json.dumps(bundle, indent=2), encoding='utf-8')
print(f'Prepared {len(items)} reference exercises.')
