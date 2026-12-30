import 'package:guitar_practice/features/practice/exercise.dart';

const _c = ChordShape('C', [null, 3, 2, 0, 1, 0]);
const _g = ChordShape('G', [3, 2, 0, 0, 0, 3]);
const _d = ChordShape('D', [null, null, 0, 2, 3, 2]);
const _a = ChordShape('A', [null, 0, 2, 2, 2, 0]);
const _e = ChordShape('E', [0, 2, 2, 1, 0, 0]);
const _em = ChordShape('Em', [0, 2, 2, 0, 0, 0]);
const _am = ChordShape('Am', [null, 0, 2, 2, 1, 0]);
const _f = ChordShape('F', [1, 3, 3, 2, 1, 1]);
const _bm = ChordShape('Bm', [null, 2, 4, 4, 3, 2]);
const _dm7 = ChordShape('Dm7', [null, 5, 7, 5, 6, 5]);
const _g7 = ChordShape('G7', [3, 5, 3, 4, 3, 3]);
const _cmaj7 = ChordShape('Cmaj7', [null, 3, 5, 4, 5, 3]);

const _major = {0, 2, 4, 5, 7, 9, 11};
const _naturalMinor = {0, 2, 3, 5, 7, 8, 10};
const _minorPentatonic = {0, 3, 5, 7, 10};
const _blues = {0, 3, 5, 6, 7, 10};

const exercises = <Exercise>[
  Exercise(
    id: 'stretch',
    category: ExerciseCategory.warmup,
    level: Level.beginner,
    title: '手と指のストレッチ',
    description:
        '手首をゆっくり回し、指を1本ずつ軽く反らせてほぐします。'
        '痛みを感じる手前で止め、反動はつけません。',
  ),
  Exercise(
    id: 'chromatic_1234',
    category: ExerciseCategory.warmup,
    level: Level.beginner,
    title: 'クロマチック 1-2-3-4',
    description:
        '人差し指から小指まで、1フレットに1本ずつ使います。'
        '6弦から1弦まで同じ形で進み、終わったら逆の順で戻ります。',
    bpm: 60,
    tab: [
      (6, 1), (6, 2), (6, 3), (6, 4), //
      (5, 1), (5, 2), (5, 3), (5, 4),
      (4, 1), (4, 2), (4, 3), (4, 4),
    ],
  ),
  Exercise(
    id: 'chromatic_1324',
    category: ExerciseCategory.warmup,
    level: Level.intermediate,
    title: 'クロマチック 1-3-2-4',
    description:
        '指の順番を入れ替えて独立性を鍛えます。'
        '押さえた指は、次に使うまで弦の近くに残します。',
    bpm: 70,
    tab: [
      (6, 5), (6, 7), (6, 6), (6, 8), //
      (5, 5), (5, 7), (5, 6), (5, 8),
      (4, 5), (4, 7), (4, 6), (4, 8),
    ],
  ),
  Exercise(
    id: 'spider',
    category: ExerciseCategory.warmup,
    level: Level.advanced,
    title: 'スパイダー',
    description:
        '隣り合う2本の弦を行き来しながら、指を1本ずつ動かします。'
        '動かさない指を浮かせないのがポイントです。',
    bpm: 70,
    tab: [
      (6, 5), (5, 6), (6, 7), (5, 8), //
      (5, 5), (6, 6), (5, 7), (6, 8),
    ],
  ),
  Exercise(
    id: 'open_picking',
    category: ExerciseCategory.technique,
    level: Level.beginner,
    title: '開放弦のオルタネイトピッキング',
    description:
        'ダウンとアップを交互に、1拍に2回弾きます。'
        '音の大きさと長さをそろえることに集中します。',
    bpm: 60,
    tab: [
      (6, 0), (6, 0), (6, 0), (6, 0), //
      (5, 0), (5, 0), (5, 0), (5, 0),
      (4, 0), (4, 0), (4, 0), (4, 0),
    ],
  ),
  Exercise(
    id: 'eight_beat',
    category: ExerciseCategory.technique,
    level: Level.beginner,
    title: '8ビートのストローク',
    description:
        '1拍に2回、腕を同じ速さで振り続けます。'
        '「ダウン・ダウン・アップ・（空振り）アップ・ダウン・アップ」のように、'
        '弾かないところも腕は止めません。',
    bpm: 70,
    chords: [_em],
  ),
  Exercise(
    id: 'hammer_pull',
    category: ExerciseCategory.technique,
    level: Level.intermediate,
    title: 'ハンマリングとプリング',
    description:
        '最初の音だけピッキングし、あとは左手の指だけで鳴らします。'
        'ピッキングした音と同じ大きさを目指します。',
    bpm: 70,
    tab: [
      (3, 5), (3, 7), (3, 5), (3, 7), //
      (2, 5), (2, 8), (2, 5), (2, 8),
      (1, 5), (1, 8), (1, 5), (1, 8),
    ],
  ),
  Exercise(
    id: 'arpeggio',
    category: ExerciseCategory.technique,
    level: Level.intermediate,
    title: 'Amのアルペジオ',
    description:
        'コードを押さえたまま、1音ずつ弾きます。'
        '前の音を響かせたまま、次の音に重ねます。',
    bpm: 70,
    tab: [
      (5, 0), (3, 2), (2, 1), (1, 0), //
      (2, 1), (3, 2),
    ],
    chords: [_am],
  ),
  Exercise(
    id: 'bend',
    category: ExerciseCategory.technique,
    level: Level.intermediate,
    title: 'チョーキング',
    description:
        '3弦7フレットを薬指で押し上げ、9フレットと同じ高さ（1音上）まで上げます。'
        '先に9フレットの音を聴いて、合っているか確かめます。'
        '人差し指と中指も添えて、手首の回転で上げます。',
    tab: [(3, 9), (3, 7)],
  ),
  Exercise(
    id: 'string_skip',
    category: ExerciseCategory.technique,
    level: Level.advanced,
    title: '弦飛びピッキング',
    description:
        '間の弦を飛ばしながら、オルタネイトピッキングを崩さずに弾きます。'
        '飛ばした弦が鳴らないように、右手の振り幅を小さく保ちます。',
    bpm: 80,
    tab: [
      (6, 5), (4, 5), (5, 5), (3, 5), //
      (4, 5), (2, 5), (3, 5), (1, 5),
    ],
  ),
  Exercise(
    id: 'cutting',
    category: ExerciseCategory.technique,
    level: Level.advanced,
    title: '16ビートのカッティング',
    description:
        '1拍に4回、手首で振り続けます。左手の力を抜いて音を消し、'
        '鳴らす音と消す音をはっきり分けます。',
    bpm: 70,
    chords: [_dm7],
  ),
  Exercise(
    id: 'c_major_open',
    category: ExerciseCategory.scale,
    level: Level.beginner,
    title: 'Cメジャー（開放弦）',
    description: '6弦側から1弦側へ上がり、同じ道を下ります。音の名前を声に出すと覚えやすくなります。',
    bpm: 60,
    scale: ScaleShape(root: 0, intervals: _major, fromFret: 0, toFret: 3),
  ),
  Exercise(
    id: 'a_minor_penta',
    category: ExerciseCategory.scale,
    level: Level.beginner,
    title: 'Aマイナーペンタトニック',
    description: '5フレットに人差し指を置く、ロックやブルースの基本の形です。1本の弦で2音ずつ弾きます。',
    bpm: 60,
    scale: ScaleShape(
      root: 9,
      intervals: _minorPentatonic,
      fromFret: 5,
      toFret: 8,
    ),
  ),
  Exercise(
    id: 'a_blues',
    category: ExerciseCategory.scale,
    level: Level.intermediate,
    title: 'Aブルーススケール',
    description: 'ペンタトニックに、ブルーノートを1音加えた形です。加わった音は、次の音へ流すように弾きます。',
    bpm: 70,
    scale: ScaleShape(root: 9, intervals: _blues, fromFret: 5, toFret: 8),
  ),
  Exercise(
    id: 'a_natural_minor',
    category: ExerciseCategory.scale,
    level: Level.intermediate,
    title: 'Aナチュラルマイナー',
    description: '3弦だけ、人差し指を1フレット下げて弾きます。位置がずれるところをゆっくり確認します。',
    bpm: 70,
    scale: ScaleShape(
      root: 9,
      intervals: _naturalMinor,
      fromFret: 4,
      toFret: 8,
    ),
  ),
  Exercise(
    id: 'c_major_7',
    category: ExerciseCategory.scale,
    level: Level.advanced,
    title: 'Cメジャー（7フレット）',
    description: '1本の弦に2〜3音ずつ並ぶ形です。弦を移るときもピッキングの向きを崩しません。',
    bpm: 80,
    scale: ScaleShape(root: 0, intervals: _major, fromFret: 7, toFret: 10),
  ),
  Exercise(
    id: 'em_am',
    category: ExerciseCategory.chord,
    level: Level.beginner,
    title: 'EmとAmの切り替え',
    description: '4拍ごとに切り替えます。指を1本ずつではなく、形のまま同時に動かします。',
    bpm: 60,
    chords: [_em, _am],
  ),
  Exercise(
    id: 'g_c_d',
    category: ExerciseCategory.chord,
    level: Level.beginner,
    title: 'G - C - D',
    description: '多くの曲に出てくる進行です。1弦ずつ弾いて、全部の音が鳴っているか確かめます。',
    bpm: 60,
    chords: [_g, _c, _d],
  ),
  Exercise(
    id: 'a_e_d',
    category: ExerciseCategory.chord,
    level: Level.beginner,
    title: 'A - E - D',
    description: '4拍ごとに切り替えます。間に合わないときは、テンポを落として止まらないことを優先します。',
    bpm: 60,
    chords: [_a, _e, _d],
  ),
  Exercise(
    id: 'c_am_f_g',
    category: ExerciseCategory.chord,
    level: Level.intermediate,
    title: 'C - Am - F - G',
    description: 'Fは人差し指で全部の弦を押さえます。指の側面を使い、親指はネックの裏の真ん中に置きます。',
    bpm: 70,
    chords: [_c, _am, _f, _g],
  ),
  Exercise(
    id: 'd_a_bm_g',
    category: ExerciseCategory.chord,
    level: Level.intermediate,
    title: 'D - A - Bm - G',
    description: 'Bmのバレーコードを混ぜた進行です。押さえたあとに力を入れすぎていないか確かめます。',
    bpm: 70,
    chords: [_d, _a, _bm, _g],
  ),
  Exercise(
    id: 'two_five_one',
    category: ExerciseCategory.chord,
    level: Level.advanced,
    title: 'Dm7 - G7 - Cmaj7',
    description: 'ジャズの基本になる進行です。3〜7フレット付近だけで、動きを小さくつなぎます。',
    bpm: 80,
    chords: [_dm7, _g7, _cmaj7],
  ),
];
