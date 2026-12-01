"""One-time reproducible conversion of the original Swift library and vector artwork."""
import pathlib, re, json
root = pathlib.Path(__file__).resolve().parent
target = root / 'core/src/main/kotlin/com/trainer/core'
swift = (root.parent / 'Sources/TrainerCore/Library.swift').read_text(encoding='utf-8')
pattern = r'\("([^"]+)", "([^"]+)", "([^"]+)", \.(\w+), \[([^\]]*)\], \[([^\]]*)\], "([^"]+)", (true|false)\)'
rows = re.findall(pattern, swift)
assert len(rows) == 26
def q(value): return json.dumps(value, ensure_ascii=False)
def muscles(value): return 'listOf(' + ', '.join('Muscle.' + x for x in re.findall(r'\.(\w+)', value)) + ')'
lines = ['package com.trainer.core', '', '// Converted from the original library; stable IDs preserve iOS backups.', 'object Library {', '    val exercises = listOf(']
for i, (name, equipment, pattern, kind, primary, secondary, cue, unilateral) in enumerate(rows):
    lines.append(f'        Exercise("00000000-0000-4000-8000-{i+1:012}", {q(name)}, {q(equipment)}, {q(pattern)}, LoadKind.{kind}, {muscles(primary)}, {muscles(secondary)}, {q(cue)}, {unilateral}),')
lines += ['    )', '    val routines = listOf("Full body A" to listOf(0, 3, 11, 19), "Full body B" to listOf(6, 14, 8, 22)).mapIndexed { ri, (name, indices) ->', '        fun stable(index: Int) = "00000000-0000-4000-9000-" + index.toString().padStart(12, \'0\')', '        Routine(stable(ri + 1), name, indices.mapIndexed { ei, index ->', '            SessionExercise(id = stable(1000 + ri * 100 + ei * 10), exerciseID = exercises[index].id,', '                sets = List(3) { si -> SetRecord(id = stable(1001 + ri * 100 + ei * 10 + si)) })', '        })', '    }', '}']
(target / 'Library.kt').write_text('\n'.join(lines) + '\n', encoding='utf-8')
swift = (root.parent / 'Sources/TrainerCore/Anatomy.swift').read_text(encoding='utf-8')
lines = ['package com.trainer.core', '', 'data class AnatomyRegion(val id: String, val muscle: Muscle?, val path: String, val mirrored: Boolean = false)', 'object Anatomy {']
for name in ['common', 'front', 'back', 'side']:
    body = re.search(r'(?:let ' + name + r': \[AnatomyRegion\] = \[)(.*?)(?:\n\s*\])', swift, re.S).group(1)
    lines.append(f'    private val {name} = listOf(')
    for ident, muscle, path, mirror in re.findall(r'\.init\("([^"]+)", (nil|\.\w+), "([^"]+)"(, mirrored: true)?\)', body):
        m = 'null' if muscle == 'nil' else 'Muscle' + muscle
        lines.append(f'        AnatomyRegion({q(ident)}, {m}, {q(path)}, {str(bool(mirror)).lower()}),')
    lines.append('    )')
lines += ['    fun regions(view: String): List<AnatomyRegion> {', '        val arms = setOf("shoulder", "triceps", "biceps", "forearm", "hand")', '        return if (view == "Side") side.filter { it.id !in arms } + side.filter { it.id in arms }', '            else common + if (view == "Back") back else front', '    }', '}']
(target / 'Anatomy.kt').write_text('\n'.join(lines) + '\n', encoding='utf-8')
print('Converted 26 exercises, 2 routines, and all anatomy paths.')
