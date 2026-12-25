/// Уровень и правильный перевод берём из основного словаря по ключу en.
/// Для пропуска в предложении ответ — само английское слово.
/// Варианты подобраны вручную, чтобы исключить синонимы и подсказки по форме.
typedef PlacementItem = ({String? sentence, List<String> alternatives});

const placementBank = <String, PlacementItem>{
  // A1
  'bread': (sentence: null, alternatives: ['масло', 'сыр', 'сахар']),
  'street': (sentence: null, alternatives: ['город', 'площадь', 'мост']),
  'tired': (sentence: null, alternatives: ['весёлый', 'сердитый', 'сильный']),
  'kitchen': (sentence: null, alternatives: ['спальня', 'гостиная', 'ванная']),
  'wait': (sentence: null, alternatives: ['спать', 'идти', 'помогать']),
  'young': (sentence: null, alternatives: ['старый', 'высокий', 'добрый']),
  'cold': (
    sentence: 'It is ___ outside. Put on a warm coat.',
    alternatives: ['hot', 'sweet', 'long'],
  ),
  'teacher': (
    sentence: 'Our English ___ gives us homework.',
    alternatives: ['driver', 'doctor', 'cook'],
  ),
  'buy': (
    sentence: 'How much is that shirt? I want to ___ it.',
    alternatives: ['drink', 'build', 'eat'],
  ),
  'window': (
    sentence: 'I can see the garden through the ___.',
    alternatives: ['chair', 'floor', 'roof'],
  ),
  'read': (
    sentence: 'Can you ___ this word out loud?',
    alternatives: ['drink', 'close', 'wash'],
  ),
  'empty': (
    sentence: 'There is nothing in the box. It is ___.',
    alternatives: ['full', 'late', 'hungry'],
  ),

  // A2
  'wide': (sentence: null, alternatives: ['узкий', 'глубокий', 'тонкий']),
  'wallet': (sentence: null, alternatives: ['чемодан', 'карман', 'ремень']),
  'repair': (sentence: null, alternatives: ['ломать', 'терять', 'покупать']),
  'noisy': (sentence: null, alternatives: ['тихий', 'грязный', 'опасный']),
  'although': (sentence: null, alternatives: ['потому что', 'пока', 'если']),
  'refuse': (
    sentence: null,
    alternatives: ['обещать', 'соглашаться', 'просить'],
  ),
  'borrow': (
    sentence: 'May I ___ your pen? I will give it back in a minute.',
    alternatives: ['lend', 'keep', 'sell'],
  ),
  'melt': (
    sentence: 'Leave ice in the sun and it will ___.',
    alternatives: ['freeze', 'grow', 'burn'],
  ),
  'invite': (
    sentence: 'Who shall we ___ to our party?',
    alternatives: ['arrive', 'visit', 'join'],
  ),
  'mirror': (
    sentence: 'I looked in the ___ to check my hair.',
    alternatives: ['pocket', 'sink', 'drawer'],
  ),
  'passenger': (
    sentence: 'I paid for a bus ticket. I was a ___, not the driver.',
    alternatives: ['pilot', 'mechanic', 'guide'],
  ),
  'instead': (
    sentence: 'There was no tea, so I had coffee ___.',
    alternatives: ['also', 'still', 'yet'],
  ),

  // B1
  'previous': (
    sentence: null,
    alternatives: ['следующий', 'нынешний', 'временный'],
  ),
  'prevent': (
    sentence: null,
    alternatives: ['разрешать', 'предсказывать', 'откладывать'],
  ),
  'majority': (
    sentence: null,
    alternatives: ['меньшинство', 'количество', 'половина'],
  ),
  'reliable': (
    sentence: null,
    alternatives: ['выгодный', 'зависимый', 'опасный'],
  ),
  'requirement': (
    sentence: null,
    alternatives: ['предложение', 'разрешение', 'достижение'],
  ),
  'eventually': (
    sentence: null,
    alternatives: ['время от времени', 'на самом деле', 'с самого начала'],
  ),
  'afford': (
    sentence: 'The rent is so high that I cannot ___ to live here.',
    alternatives: ['earn', 'owe', 'spend'],
  ),
  'deadline': (
    sentence:
        'Friday is the ___ for applications. Later entries will be rejected.',
    alternatives: ['purpose', 'reward', 'reason'],
  ),
  'delay': (
    sentence: 'Our train arrived an hour late because of a ___.',
    alternatives: ['discount', 'departure', 'distance'],
  ),
  'avoid': (
    sentence: 'We left early to ___ getting stuck in traffic.',
    alternatives: ['allow', 'arrange', 'admit'],
  ),
  'disappointed': (
    sentence: 'I expected a lot more from the film. I felt ___.',
    alternatives: ['satisfied', 'delighted', 'relieved'],
  ),
  'available': (
    sentence: 'All rooms are booked. None are ___ tonight.',
    alternatives: ['occupied', 'reserved', 'expensive'],
  ),

  // B2
  'infer': (
    sentence: null,
    alternatives: ['собирать факты', 'менять мнение', 'приводить пример'],
  ),
  'indifferent': (
    sentence: null,
    alternatives: ['независимый', 'недовольный', 'нерешительный'],
  ),
  'incentive': (
    sentence: null,
    alternatives: ['препятствие', 'намерение', 'ограничение'],
  ),
  'thorough': (
    sentence: null,
    alternatives: ['случайный', 'внешний', 'срочный'],
  ),
  'overlook': (
    sentence: null,
    alternatives: ['смотреть свысока', 'наблюдать за кем-то', 'подводить итог'],
  ),
  'feasible': (
    sentence: null,
    alternatives: ['обязательный', 'рискованный', 'желательный'],
  ),
  'scarce': (
    sentence:
        'After months without rain, drinking water became ___ and had to be rationed.',
    alternatives: ['abundant', 'affordable', 'accessible'],
  ),
  'concise': (
    sentence:
        'The editor asked us to make the report more ___ by cutting unnecessary detail.',
    alternatives: ['lengthy', 'vague', 'repetitive'],
  ),
  'ambiguous': (
    sentence: 'The wording is ___ and can be understood in two different ways.',
    alternatives: ['precise', 'explicit', 'consistent'],
  ),
  'resemble': (
    sentence:
        'The twins ___ each other so closely that even friends mix them up.',
    alternatives: ['replace', 'require', 'remind'],
  ),
  'discrepancy': (
    sentence: 'The totals should match. Can you explain the ___ between them?',
    alternatives: ['agreement', 'similarity', 'balance'],
  ),
  'retain': (
    sentence: 'A good flask should ___ heat for hours, keeping your tea hot.',
    alternatives: ['release', 'waste', 'consume'],
  ),

  // C1
  'impartial': (
    sentence: null,
    alternatives: ['равнодушный', 'неполный', 'неуместный'],
  ),
  'dubious': (
    sentence: null,
    alternatives: ['предсказуемый', 'убедительный', 'влиятельный'],
  ),
  'meticulous': (
    sentence: null,
    alternatives: ['изобретательный', 'нерешительный', 'самоуверенный'],
  ),
  'compelling': (
    sentence: null,
    alternatives: ['противоречивый', 'поверхностный', 'запутанный'],
  ),
  'incessant': (
    sentence: null,
    alternatives: ['беспорядочный', 'непредсказуемый', 'незначительный'],
  ),
  'notorious': (
    sentence: null,
    alternatives: [
      'всеми уважаемый',
      'мало кому знакомый',
      'широко обсуждаемый',
    ],
  ),
  'obsolete': (
    sentence:
        'Digital cameras made much of the old equipment ___, and it is no longer in use.',
    alternatives: ['essential', 'versatile', 'portable'],
  ),
  'lenient': (
    sentence:
        'Despite the serious offence, the judge was unusually ___ and imposed only a small fine.',
    alternatives: ['severe', 'vocal', 'impatient'],
  ),
  'alleviate': (
    sentence: 'The treatment cannot cure the disease, but it can ___ the pain.',
    alternatives: ['aggravate', 'predict', 'quantify'],
  ),
  'breach': (
    sentence:
        'Disclosing a client’s private records without permission is a ___ of confidentiality.',
    alternatives: ['pledge', 'safeguard', 'guarantee'],
  ),
  'volatile': (
    sentence: 'Prices can double or halve in a day. The market is highly ___.',
    alternatives: ['predictable', 'regulated', 'stable'],
  ),
  'stringent': (
    sentence:
        'After the accident, safety checks became more ___, with no exceptions allowed.',
    alternatives: ['casual', 'permissive', 'sporadic'],
  ),
};
