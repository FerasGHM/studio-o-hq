"""All words in the pack. Arabic written as Arabic first; English is a parallel, not a literal translation.

Religious texts: copied from the named source; see ../VERIFY.md for the check record.
"""

GOOD_DEEDS = [
    ("plate", "ساعد في تجهيز مائدة الإفطار", "Help set the table for iftar"),
    ("smile", "ابتسم في وجه كل من تقابله اليوم", "Smile at everyone you meet today"),
    ("phone", "اتصل بجدّك أو جدّتك", "Call your grandma or grandpa"),
    ("heart", "شارك وجبتك الخفيفة مع غيرك", "Share your snack with someone"),
    ("chat", "قل «شكرًا» خمس مرّات اليوم", "Say “thank you” five times today"),
    ("broom", "رتّب غرفتك دون أن يطلب منك أحد", "Tidy your room without being asked"),
    ("plant", "اسقِ نبتة في البيت", "Water a plant at home"),
    ("bird", "ضع طعامًا وماءً للطيور", "Put out food and water for the birds"),
    ("envelope", "اصنع بطاقة جميلة لجيرانك", "Make a card for your neighbours"),
    ("book", "اقرأ صفحة من القرآن مع أحد والديك", "Read a page of Quran with a parent"),
    ("dates", "قدّم التمر لأفراد عائلتك عند الإفطار", "Hand out dates to your family at iftar"),
    ("cup", "اسكب الماء لعائلتك عند الإفطار", "Pour water for your family at iftar"),
    ("coins", "ضع قطعًا نقدية في حصّالة الصدقة", "Put some coins in the charity jar"),
    ("heart", "عانق أمّك أو أباك وقل: «أحبّك»", "Hug your mum or dad and say “I love you”"),
    ("drop", "ساعد في غسل الصحون بعد الإفطار", "Help wash the dishes after iftar"),
    ("gift", "تبرّع بلعبة لم تعد تستعملها", "Give away a toy you no longer use"),
    ("dua", "احفظ دعاءً جديدًا", "Learn a new dua by heart"),
    ("people", "ألقِ السلام على كل من تقابله", "Say salam to everyone you meet"),
    ("hourglass", "كن صبورًا اليوم ولا تتذمّر", "Be patient today: no complaining"),
    ("chatheart", "قل لأحدهم كلمة طيبة عنه", "Tell someone something kind about them"),
    ("moon", "ساعد في تحضير السحور", "Help get suhoor ready"),
    ("shoe", "رتّب الأحذية عند باب البيت", "Line up the shoes by the front door"),
    ("pencil", "اكتب رسالة شكر لمعلّمك أو معلّمتك", "Write a thank-you note to your teacher"),
    ("bin", "التقط ورقة أو علبة ملقاة وضعها في سلّة المهملات", "Pick up a piece of litter and bin it"),
    ("dua", "ادعُ الله لشخص آخر", "Make dua for someone else"),
    ("house", "شارك جيرانك طبقًا من طعام الإفطار", "Share a dish of iftar with your neighbours"),
    ("blocks", "العب بلطف مع إخوتك", "Play kindly with your brothers and sisters"),
    ("mosque", "اذهب إلى المسجد مع عائلتك", "Go to the mosque with your family"),
    ("bulb", "أطفئ الأضواء التي لا تحتاجها", "Switch off lights you don't need"),
    ("lantern", "ساعد في تجهيز زينة العيد", "Help make the Eid decorations"),
]

# Each: (key, arabic with tashkeel, english meaning, reference en, reference ar, title en, title ar)
DUAS = [
    ("fasting", "يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُواْ كُتِبَ عَلَيۡكُمُ ٱلصِّيَامُ كَمَا كُتِبَ عَلَى ٱلَّذِينَ مِن قَبۡلِكُمۡ لَعَلَّكُمۡ تَتَّقُونَ",
     "O you who believe, fasting has been prescribed for you as it was prescribed for those before you, so that you may be mindful of Allah.",
     "Quran 2:183", "سورة البقرة، الآية 183", "Why we fast", "لماذا نصوم؟"),
    ("month", "شَهۡرُ رَمَضَانَ ٱلَّذِيٓ أُنزِلَ فِيهِ ٱلۡقُرۡءَانُ هُدٗى لِّلنَّاسِ",
     "The month of Ramadan is the month in which the Quran was sent down as guidance for people.",
     "Quran 2:185 (opening words)", "سورة البقرة، من الآية 185", "The month of the Quran", "شهر القرآن"),
    ("qadr", "لَيۡلَةُ ٱلۡقَدۡرِ خَيۡرٞ مِّنۡ أَلۡفِ شَهۡرٖ",
     "The Night of Decree is better than a thousand months.",
     "Quran 97:3", "سورة القدر، الآية 3", "The best night", "أفضل ليلة"),
    ("iftar", "ذَهَبَ الظَّمَأُ وَابْتَلَّتِ الْعُرُوقُ وَثَبَتَ الأَجْرُ إِنْ شَاءَ اللَّهُ",
     "The thirst is gone, the veins are moist, and the reward is certain, if Allah wills.",
     "Sunan Abi Dawud 2357", "رواه أبو داود (2357)", "When breaking the fast", "عند الإفطار"),
    ("eating", "بِسْمِ اللَّهِ أَوَّلَهُ وَآخِرَهُ",
     "In the name of Allah, at its beginning and at its end. (Say it if you forgot to say bismillah before eating.)",
     "Sunan Abi Dawud 3767", "رواه أبو داود (3767)", "If you forget bismillah", "إذا نسيت التسمية"),
    ("forgive", "اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي",
     "O Allah, You are the One who pardons and You love to pardon, so pardon me.",
     "Sunan Ibn Majah 3850", "رواه ابن ماجه (3850)", "In the last ten nights", "في العشر الأواخر"),
]

JOURNAL = [
    ("My Ramadan goals", "أهدافي في رمضان", [
        ("This Ramadan, I want to…", "في رمضان هذا العام أريد أن…", "lines", 4),
        ("A surah or dua I want to learn", "سورة أو دعاء أريد أن أحفظه", "lines", 2),
        ("One habit I want to change", "عادة أريد أن أغيّرها", "lines", 2),
        ("Draw yourself on the first day of Ramadan", "ارسم نفسك في أول يوم من رمضان", "draw", 0),
    ]),
    ("Week 1", "الأسبوع الأول", [
        ("What are you most excited about this Ramadan?", "ما أكثر شيء تتحمّس له في رمضان هذا العام؟", "lines", 3),
        ("How did you feel on your first day of fasting?", "كيف شعرت في أول يوم صيام؟", "lines", 3),
        ("Draw your family's iftar table", "ارسم مائدة الإفطار في بيتكم", "draw", 0),
    ]),
    ("Week 2", "الأسبوع الثاني", [
        ("Who did you help this week, and how?", "من ساعدت هذا الأسبوع؟ وكيف؟", "lines", 3),
        ("What new thing did you learn about Islam?", "ما الشيء الجديد الذي تعلّمته عن الإسلام؟", "lines", 3),
        ("Draw something you are thankful for", "ارسم شيئًا تشكر الله عليه", "draw", 0),
    ]),
    ("Week 3", "الأسبوع الثالث", [
        ("What was hard this week? What helped you keep going?", "ما الذي كان صعبًا هذا الأسبوع؟ وما الذي ساعدك على الاستمرار؟", "lines", 3),
        ("Write a dua for someone you love", "اكتب دعاءً لشخص تحبّه", "lines", 3),
        ("Draw your favourite Ramadan moment so far", "ارسم أجمل لحظة عشتها في رمضان حتى الآن", "draw", 0),
    ]),
    ("Week 4", "الأسبوع الرابع", [
        ("Which good deed made you happiest?", "أيّ عمل طيب أسعدك أكثر من غيره؟", "lines", 3),
        ("What good habit will you keep after Ramadan?", "ما العادة الطيبة التي ستستمر عليها بعد رمضان؟", "lines", 3),
        ("Draw how you will celebrate Eid", "ارسم كيف ستحتفل بالعيد", "draw", 0),
    ]),
]

WS_EN = ["RAMADAN", "FASTING", "LANTERN", "CRESCENT", "IFTAR", "SUHOOR", "QURAN", "CHARITY",
         "PRAYER", "DATES", "EID", "MOSQUE", "KINDNESS", "FAMILY"]
# Arabic words for the word search, each with its English gloss for the word bank
WS_AR = [("رمضان", "Ramadan"), ("صيام", "fasting"), ("فانوس", "lantern"), ("هلال", "crescent"),
         ("إفطار", "iftar"), ("سحور", "suhoor"), ("قرآن", "Quran"), ("صدقة", "charity"),
         ("صلاة", "prayer"), ("تمر", "dates"), ("عيد", "Eid"), ("مسجد", "mosque")]
