// lib/web/data/islamic_articles_more.dart
// Further Islamic Studies articles (see islamic_articles.dart for the format
// and sourcing rules). Every quotation carries its surah:ayah or hadith
// collection and number.

import 'islamic_articles.dart';

const _h = 'assets/web_assets/home_page/';
const _i = 'assets/images/';

const moreArticles = <IslamicArticle>[
  // ════════════════════════════ AQEEDAH ════════════════════════════════════
  IslamicArticle(
    slug: 'six-pillars-of-iman',
    title: 'The Six Pillars of Iman',
    category: 'Aqeedah',
    image: '${_i}Holy Quran.png',
    excerpt:
        'Belief in Allah, His angels, His books, His messengers, the Last Day '
        'and the divine decree: the core of what a Muslim believes.',
    body: [
      ArticleParagraph(
        'When the angel Jibril came to the Prophet ﷺ in the form of a man and '
        'asked him about Islam, iman and ihsan, the Prophet ﷺ defined iman in '
        'six parts. This hadith is known as the Hadith of Jibril and is often '
        'called the "mother of the Sunnah".',
      ),
      ArticleEvidence(
        'Iman is that you believe in Allah, His angels, His books, His '
            'messengers and the Last Day, and that you believe in the decree, its '
            'good and its bad.',
        'Sahih Muslim 8',
        isQuran: false,
      ),
      ArticleHeading('The six pillars'),
      ArticleList([
        'Allah: One, without partner, with perfect names and attributes.',
        'The angels: created servants who carry out Allah\'s commands.',
        'The books: the Torah, the Psalms, the Gospel, the Scrolls of Ibrahim '
            'and Musa, and the Quran, the final and preserved revelation.',
        'The messengers: from Adam and Nuh to Ibrahim, Musa and Isa, ending '
            'with Muhammad ﷺ, the Seal of the Prophets.',
        'The Last Day: resurrection, judgement, Paradise and Hell.',
        'Al-Qadr: Allah\'s knowledge, writing, will and creation of all '
            'things.',
      ]),
      ArticleEvidence(
        'The Messenger has believed in what was revealed to him from his '
            'Lord, and so have the believers. All of them have believed in Allah, '
            'His angels, His books and His messengers.',
        'Surah Al-Baqarah 2:285',
      ),
      ArticleHeading('Belief that shows in action'),
      ArticleParagraph(
        'Iman in Islam is not only a statement. Scholars of the Sunnah define '
        'it as belief in the heart, declaration with the tongue and action '
        'with the limbs, and they teach that it increases with obedience and '
        'decreases with sin. Learning these six pillars well is the first '
        'step to a faith that is firm and alive.',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'belief-in-the-angels',
    title: 'Belief in the Angels',
    category: 'Aqeedah',
    image: '${_h}lanten.png',
    excerpt:
        'Who the angels are, what they do, and how believing in them changes '
        'the way we live.',
    body: [
      ArticleParagraph(
        'Angels are a creation of Allah we cannot see. The Prophet ﷺ said '
        'that the angels were created from light, the jinn from smokeless '
        'fire, and Adam from what has been described to you (Sahih Muslim '
        '2996). They do not disobey Allah and do what they are commanded '
        '(At-Tahrim 66:6).',
      ),
      ArticleHeading('Angels named in the Quran and Sunnah'),
      ArticleList([
        'Jibril, who brought revelation to the prophets.',
        'Mika\'il, entrusted with rain and provision.',
        'Israfil, who will blow the Trumpet.',
        'The Angel of Death, who takes souls at their appointed time '
            '(As-Sajdah 32:11).',
        'Malik, the keeper of Hell (Az-Zukhruf 43:77).',
      ]),
      ArticleHeading('The angels who record'),
      ArticleEvidence(
        'Man does not utter any word except that with him is an observer, '
            'ready to record.',
        'Surah Qaf 50:18',
      ),
      ArticleParagraph(
        'Surah Al-Infitar describes them as noble recorders who know what you '
        'do (82:10–12). Remembering them is a reason to guard the tongue and '
        'to be careful even when alone.',
      ),
      ArticleHeading('Angels and the believers'),
      ArticleParagraph(
        'Angels pray for the believers and ask forgiveness for them (Ghafir '
        '40:7). They surround gatherings of remembrance, and the Prophet ﷺ '
        'said that when people gather to recite and study the Book of Allah, '
        'tranquillity descends on them, mercy covers them and the angels '
        'surround them (Sahih Muslim 2699).',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'belief-in-the-last-day',
    title: 'Belief in the Last Day',
    category: 'Aqeedah',
    image: '${_h}arabic_dacoration.png',
    excerpt:
        'Every soul will taste death and every deed will be weighed. Why '
        'belief in the Hereafter gives life its meaning.',
    body: [
      ArticleEvidence(
        'Every soul will taste death, and you will only be given your full '
            'reward on the Day of Resurrection.',
        'Surah Aal Imran 3:185',
      ),
      ArticleParagraph(
        'Belief in the Last Day includes everything Allah and His Messenger ﷺ '
        'told us about what happens after death: the questioning in the '
        'grave, the resurrection, the gathering, the reckoning, the scale, '
        'the bridge, and Paradise and Hell.',
      ),
      ArticleHeading('Nothing is lost'),
      ArticleEvidence(
        'Whoever does an atom\'s weight of good will see it, and whoever does '
            'an atom\'s weight of evil will see it.',
        'Surah Az-Zalzalah 99:7–8',
      ),
      ArticleParagraph(
        'No act of kindness is too small to count, and no injustice escapes '
        'Allah\'s knowledge. This brings comfort to the wronged and a warning '
        'to the wrongdoer.',
      ),
      ArticleHeading('How it shapes life'),
      ArticleList([
        'It gives purpose: this life is a test (Al-Mulk 67:2).',
        'It brings patience: what is lost here is not lost forever.',
        'It encourages good deeds done without any reward from people.',
        'It restrains from wrong even when no one is watching.',
      ]),
      ArticleParagraph(
        'The Prophet ﷺ advised Abdullah ibn Umar: "Be in this world as if you '
        'were a stranger or a traveller" (Sahih al-Bukhari 6416). A traveller '
        'uses what he needs on the road but keeps his eyes on the '
        'destination.',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'qadr-belief-in-divine-decree',
    title: 'Qadr: Belief in the Divine Decree',
    category: 'Aqeedah',
    image: '${_i}tasbih beads.png',
    excerpt:
        'Allah knows, has written, wills and creates all things, and we are '
        'still responsible for our choices. How the two fit together.',
    body: [
      ArticleEvidence(
        'Indeed, all things We created with a measure.',
        'Surah Al-Qamar 54:49',
      ),
      ArticleParagraph(
        'Belief in al-Qadr is the sixth pillar of iman. Scholars describe four '
        'levels: Allah\'s knowledge of everything before it happens, His '
        'writing of it in the Preserved Tablet, His will, without which '
        'nothing happens, and His creation of all things, including the '
        'deeds of His servants.',
      ),
      ArticleHeading('Choice and responsibility'),
      ArticleParagraph(
        'Believing in the decree does not cancel human choice. Allah gave '
        'people will and ability and will judge them for what they chose. '
        'When the companions asked whether they should rely on what was '
        'written and leave deeds, the Prophet ﷺ said, "Act, for each person '
        'is eased towards what he was created for" (Sahih al-Bukhari 4949).',
      ),
      ArticleHeading('Peace in hardship'),
      ArticleEvidence(
        'Know that if the whole nation gathered to benefit you with something, '
            'they would not benefit you except with what Allah had already written '
            'for you. The pens have been lifted and the pages have dried.',
        "Jami' at-Tirmidhi 2516",
        isQuran: false,
      ),
      ArticleParagraph(
        'This frees the believer from both despair and arrogance. Surah '
        'Al-Hadid explains that every calamity was written before it '
        'happened "so that you do not grieve over what has escaped you, nor '
        'exult over what He has given you" (57:22–23).',
      ),
      ArticleHeading('Take the means'),
      ArticleParagraph(
        'Trust in Allah goes together with effort. A man asked whether he '
        'should tie his camel or trust in Allah, and the Prophet ﷺ said, '
        "\"Tie it, and trust in Allah\" (Jami' at-Tirmidhi 2517).",
      ),
    ],
  ),

  // ════════════════════════ QURANIC REFLECTIONS ════════════════════════════
  IslamicArticle(
    slug: 'surah-al-fatihah-the-opening',
    title: 'Surah Al-Fatihah: The Opening',
    category: 'Quranic Reflections',
    image: '${_i}Holy Quran.png',
    excerpt:
        'Seven ayahs recited in every unit of prayer: praise, worship and a '
        'request for guidance.',
    body: [
      ArticleParagraph(
        'Al-Fatihah is the first surah of the Quran and is recited in every '
        'rak\'ah of prayer. The Prophet ﷺ called it the greatest surah in the '
        'Quran and "the seven oft-repeated ayahs" (Sahih al-Bukhari 4474), '
        'echoing Al-Hijr 15:87.',
      ),
      ArticleHeading('A conversation with Allah'),
      ArticleParagraph(
        'In a hadith qudsi, Allah says He has divided the prayer between '
        'Himself and His servant into two halves. When the servant says, '
        '"All praise is for Allah, Lord of the worlds", Allah says, "My '
        'servant has praised Me", and so on through the surah, until the '
        'servant asks for guidance and Allah says, "This is for My servant, '
        'and My servant shall have what he asked for" (Sahih Muslim 395).',
      ),
      ArticleHeading('Its themes'),
      ArticleList([
        'Praise of Allah, Lord of all the worlds (1:2).',
        'His mercy, mentioned twice: Ar-Rahman, Ar-Rahim (1:3).',
        'The Day of Judgement, over which He alone is Master (1:4).',
        'Worship and asking for help from Him alone (1:5).',
        'The request for the straight path, the path of those He has '
            'favoured (1:6–7).',
      ]),
      ArticleEvidence(
        'You alone we worship, and You alone we ask for help.',
        'Surah Al-Fatihah 1:5',
      ),
      ArticleParagraph(
        'Reflecting on these meanings while praying turns a recitation said '
        'many times a day into a renewed promise and a sincere request.',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'ayat-al-kursi-meaning',
    title: 'Ayat al-Kursi: The Greatest Ayah',
    category: 'Quranic Reflections',
    image: '${_h}quran.png',
    excerpt:
        'Al-Baqarah 2:255 describes Allah\'s life, knowledge and power. What '
        'it says and when to recite it.',
    body: [
      ArticleParagraph(
        'The Prophet ﷺ asked Ubayy ibn Ka\'b which ayah in the Book of Allah '
        'was the greatest. Ubayy answered with Ayat al-Kursi, and the Prophet '
        'ﷺ struck his chest and said, "May knowledge be pleasing to you" '
        '(Sahih Muslim 810).',
      ),
      ArticleEvidence(
        'Allah: there is no god except Him, the Ever-Living, the Sustainer of '
        'all existence. Neither drowsiness overtakes Him nor sleep.',
        'Surah Al-Baqarah 2:255',
      ),
      ArticleHeading('What the ayah teaches'),
      ArticleList([
        'Allah is Al-Hayy, the Ever-Living, and Al-Qayyum, who sustains all '
            'things.',
        'Neither drowsiness nor sleep overtakes Him.',
        'Everything in the heavens and the earth belongs to Him.',
        'No one intercedes with Him except by His permission.',
        'He knows what is before people and behind them, and they grasp '
            'nothing of His knowledge except what He wills.',
        'His Kursi extends over the heavens and the earth, and preserving '
            'them does not tire Him.',
      ]),
      ArticleHeading('Protection before sleep'),
      ArticleParagraph(
        'In a hadith narrated by Abu Hurayrah, he was told that whoever '
        'recites Ayat al-Kursi on going to bed will have a guardian from '
        'Allah with him and no devil will come near him until morning, and '
        'the Prophet ﷺ confirmed that this was true (Sahih al-Bukhari 2311).',
      ),
      ArticleParagraph(
        'Many Muslims also recite it after each obligatory prayer. Its '
        'meaning is a lesson in Tawhid: the One described in this ayah is '
        'the only One worthy of worship and reliance.',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'surah-al-kahf-four-stories',
    title: 'Surah Al-Kahf: Four Stories, Four Trials',
    category: 'Quranic Reflections',
    image: '${_h}arabic_Entrance.png',
    excerpt:
        'The People of the Cave, the two gardens, Musa and Al-Khidr, and '
        'Dhul-Qarnayn: trials of faith, wealth, knowledge and power.',
    body: [
      ArticleParagraph(
        'Surah Al-Kahf (chapter 18) tells four stories. Scholars have noted '
        'that each one describes a trial people face and how to come through '
        'it.',
      ),
      ArticleHeading('1. The People of the Cave: the trial of faith'),
      ArticleParagraph(
        'Young believers left a society that pressured them to give up their '
        'faith and took refuge in a cave, where Allah caused them to sleep '
        'for many years (18:9–26). The lesson: hold to faith and good company.',
      ),
      ArticleHeading('2. The owner of two gardens: the trial of wealth'),
      ArticleParagraph(
        'A man proud of his gardens forgot their Giver and they were '
        'destroyed (18:32–44). His companion reminded him to say "Ma sha\' '
        'Allah, there is no power except with Allah."',
      ),
      ArticleHeading('3. Musa and Al-Khidr: the trial of knowledge'),
      ArticleParagraph(
        'Musa travelled to learn from a servant of Allah given knowledge he '
        'did not have, and saw actions whose wisdom he only understood later '
        '(18:60–82). The lesson: humility in knowledge and trust in Allah\'s '
        'wisdom.',
      ),
      ArticleHeading('4. Dhul-Qarnayn: the trial of power'),
      ArticleParagraph(
        'A ruler given authority across the earth used it justly, helped the '
        'weak and attributed his success to his Lord (18:83–98).',
      ),
      ArticleHeading('Protection from the Dajjal'),
      ArticleEvidence(
        'Whoever memorises the first ten ayahs of Surah Al-Kahf will be '
            'protected from the Dajjal.',
        'Sahih Muslim 809',
        isQuran: false,
      ),
      ArticleParagraph(
        'Many Muslims recite the whole surah every Friday, following '
        'narrations encouraging it.',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'surah-al-asr-path-to-success',
    title: 'Surah Al-Asr: The Path to Success',
    category: 'Quranic Reflections',
    image: '${_h}tree_branch.png',
    excerpt:
        'Three short ayahs that sum up what saves a person from loss: faith, '
        'good deeds, truth and patience.',
    body: [
      ArticleEvidence(
        'By time, indeed mankind is in loss, except those who believe, do '
            'righteous deeds, and advise one another to truth and advise one '
            'another to patience.',
        'Surah Al-Asr 103:1–3',
      ),
      ArticleParagraph(
        'Allah swears by time, the one resource that runs out for everyone. '
        'Every person is losing it hour by hour, and the surah names the only '
        'way not to lose.',
      ),
      ArticleHeading('Four conditions'),
      ArticleList([
        'Iman: sincere belief in Allah and all He revealed.',
        'Righteous deeds: acting on that belief.',
        'Advising one another to the truth: not keeping faith private, but '
            'inviting others to it.',
        'Advising one another to patience: supporting each other through the '
            'difficulties that come with holding to the truth.',
      ]),
      ArticleParagraph(
        'Imam ash-Shafi\'i is reported to have said that if people reflected '
        'on this surah alone, it would be enough for them. Dr. Israr Ahmed '
        'built one of his best-known books, Rah-e-Nijat, around these four '
        'conditions.',
      ),
      ArticleParagraph(
        'Notice that the last two conditions are shared ("one another"). '
        'Success in Islam is personal and collective: a believer is '
        'responsible for himself and for helping those around him.',
      ),
    ],
  ),

  // ═══════════════════════════════ SEERAH ══════════════════════════════════
  IslamicArticle(
    slug: 'first-revelation-and-early-muslims',
    title: 'The First Revelation and the Early Muslims',
    category: 'Seerah',
    image: '${_h}lanten.png',
    excerpt:
        'From the cave of Hira to the first believers: Khadijah, Abu Bakr, '
        'Ali and Zayd.',
    body: [
      ArticleParagraph(
        'Aishah described how revelation began: first with true dreams, then '
        'a love of seclusion in the cave of Hira, until the angel came and '
        'said "Read". The Prophet ﷺ replied, "I am not a reader", and after '
        'the angel pressed him three times he recited the first ayahs of '
        'Surah Al-Alaq (Sahih al-Bukhari 3).',
      ),
      ArticleEvidence(
        'Read in the name of your Lord who created, created man from a '
            'clinging substance. Read, and your Lord is the Most Generous, who '
            'taught by the pen, taught man what he did not know.',
        'Surah Al-Alaq 96:1–5',
      ),
      ArticleHeading('Khadijah\'s support'),
      ArticleParagraph(
        'He returned home trembling. Khadijah comforted him: "Allah will '
        'never disgrace you. You keep ties of kinship, help the weak, give to '
        'the poor, honour guests and help those struck by calamity" (Sahih '
        'al-Bukhari 3). She took him to her cousin Waraqah ibn Nawfal, who '
        'recognised the signs of prophethood.',
      ),
      ArticleHeading('The first believers'),
      ArticleList([
        'Khadijah, his wife, the first to believe.',
        'Abu Bakr as-Siddiq, his closest friend.',
        'Ali ibn Abi Talib, his young cousin.',
        'Zayd ibn Harithah, freed by him and raised in his home.',
      ]),
      ArticleParagraph(
        'For about three years the call was quiet, until the command came to '
        'warn his nearest kin (Ash-Shu\'ara 26:214) and to proclaim openly '
        '(Al-Hijr 15:94).',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'year-of-sorrow-and-taif',
    title: 'The Year of Sorrow and the Journey to Ta\'if',
    category: 'Seerah',
    image: '${_h}tree_branch.png',
    excerpt:
        'Losing Khadijah and Abu Talib, rejection in Ta\'if, and a mercy that '
        'answered cruelty with hope.',
    body: [
      ArticleParagraph(
        'Around the tenth year of prophethood, the Prophet ﷺ lost his uncle '
        'Abu Talib, who had protected him, and soon after his beloved wife '
        'Khadijah. The year is remembered as the Year of Sorrow.',
      ),
      ArticleHeading('Ta\'if'),
      ArticleParagraph(
        'With the pressure in Makkah growing, he walked to Ta\'if to invite '
        'its people to Islam. They rejected him and set their youths on him, '
        'who threw stones until his feet bled.',
      ),
      ArticleHeading('Mercy instead of revenge'),
      ArticleParagraph(
        'Aishah narrated that the angel of the mountains came to him and '
        'offered to crush the people between the two mountains of Makkah. '
        'He replied that he hoped Allah would bring from their descendants '
        'people who would worship Allah alone without partners (Sahih '
        'al-Bukhari 3231).',
      ),
      ArticleEvidence(
        'And We have not sent you except as a mercy to the worlds.',
        'Surah Al-Anbiya 21:107',
      ),
      ArticleHeading('After hardship, ease'),
      ArticleParagraph(
        'Soon after came the Night Journey and Ascension (Al-Isra 17:1), '
        'when the five daily prayers were given, and then the pledges of '
        'Aqabah with the people of Madinah, which opened the way to the '
        'Hijrah. The darkest year was followed by the greatest openings.',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'conquest-of-makkah',
    title: 'The Conquest of Makkah',
    category: 'Seerah',
    image: '${_i}Kaaba.png',
    excerpt:
        'In 8 AH the Prophet ﷺ returned to the city that had driven him out, '
        'and forgave it.',
    body: [
      ArticleParagraph(
        'In 6 AH the Treaty of Hudaybiyyah established a truce between the '
        'Muslims and Quraysh. When allies of Quraysh attacked allies of the '
        'Muslims, the treaty was broken, and in Ramadan of 8 AH (630 CE) the '
        'Prophet ﷺ marched on Makkah with about ten thousand believers.',
      ),
      ArticleHeading('An entry without bloodshed'),
      ArticleParagraph(
        'He announced that whoever stayed in his home, entered the Sacred '
        'Mosque or the house of Abu Sufyan would be safe. Makkah was taken '
        'with almost no fighting, and he entered with his head lowered in '
        'humility.',
      ),
      ArticleHeading('Cleansing the Kaaba'),
      ArticleParagraph('He removed the idols around the Kaaba, reciting:'),
      ArticleEvidence(
        'Truth has come and falsehood has vanished. Indeed falsehood is ever '
            'bound to vanish.',
        'Surah Al-Isra 17:81',
      ),
      ArticleHeading('Forgiveness'),
      ArticleParagraph(
        'Standing before the people who had persecuted him for years, he '
        'forgave them, recalling the words of Yusuf to his brothers: "No '
        'blame upon you today" (Yusuf 12:92).',
      ),
      ArticleParagraph(
        'Surah An-Nasr describes what followed: people entering the religion '
        'of Allah in multitudes, and the command to glorify and seek '
        'forgiveness (110:1–3).',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'the-farewell-sermon',
    title: 'The Farewell Sermon',
    category: 'Seerah',
    image: '${_h}mosque.png',
    excerpt:
        'At his only Hajj in 10 AH, the Prophet ﷺ addressed the ummah on life, '
        'property, equality and the rights of women.',
    body: [
      ArticleParagraph(
        'In 10 AH the Prophet ﷺ performed Hajj with a great gathering of '
        'Muslims, his only Hajj. On the plain of Arafah he gave a sermon '
        'whose words have been preserved in the books of hadith, especially '
        'the long narration of Jabir in Sahih Muslim (1218).',
      ),
      ArticleHeading('Key teachings'),
      ArticleList([
        'The sanctity of life and property: "Your blood and your wealth are '
            'sacred to one another, like the sanctity of this day of yours, '
            'in this month of yours, in this land of yours."',
        'The abolition of the blood feuds and the riba of the time of '
            'ignorance.',
        'Fear Allah regarding women: they have rights over you and you over '
            'them.',
        '"I have left among you that which, if you hold fast to it, you will '
            'never go astray: the Book of Allah."',
      ]),
      ArticleParagraph(
        'In another narration he said there is no superiority of an Arab over '
        'a non-Arab, nor of a non-Arab over an Arab, nor of white over black '
        'or black over white, except by taqwa (Musnad Ahmad).',
      ),
      ArticleEvidence(
        'This day I have perfected for you your religion and completed My '
            'favour upon you and have approved for you Islam as religion.',
        'Surah Al-Ma\'idah 5:3',
      ),
      ArticleParagraph(
        'This ayah was revealed on the day of Arafah. A few months later, in '
        '11 AH, the Prophet ﷺ passed away in Madinah.',
      ),
    ],
  ),

  // ════════════════════════════════ FIQH ═══════════════════════════════════
  IslamicArticle(
    slug: 'how-to-perform-wudu',
    title: 'How to Perform Wudu',
    category: 'Fiqh',
    image: '${_i}mosque interior.png',
    excerpt:
        'The ablution required for prayer, step by step, with what breaks it.',
    body: [
      ArticleEvidence(
        'O you who believe, when you rise to pray, wash your faces and your '
            'forearms to the elbows, wipe over your heads, and wash your feet to '
            'the ankles.',
        'Surah Al-Ma\'idah 5:6',
      ),
      ArticleParagraph(
        'Wudu is a condition of prayer. The Prophet ﷺ said that Allah does '
        'not accept a prayer without purification (Sahih Muslim 224).',
      ),
      ArticleHeading('Step by step'),
      ArticleList([
        'Make the intention in your heart and say "Bismillah".',
        'Wash the hands up to the wrists three times.',
        'Rinse the mouth and the nose three times.',
        'Wash the face from the hairline to the chin and ear to ear, three '
            'times.',
        'Wash the right arm to and including the elbow three times, then the '
            'left.',
        'Wipe the head once with wet hands, front to back and back again, '
            'then the ears.',
        'Wash the right foot to and including the ankle three times, then the '
            'left, washing between the toes.',
      ]),
      ArticleParagraph(
        'This is how Uthman ibn Affan demonstrated the Prophet\'s ﷺ wudu '
        '(Sahih al-Bukhari 159; Sahih Muslim 226). The four acts named in '
        'the ayah are obligatory; the rest are from the Sunnah.',
      ),
      ArticleHeading('What breaks wudu'),
      ArticleList([
        'Anything leaving the private parts (urine, stool, wind).',
        'Deep sleep in which awareness is lost.',
        'Losing consciousness.',
      ]),
      ArticleParagraph(
        'Some matters, such as touching the private parts or eating camel '
        'meat, are discussed among the schools; follow a trusted scholar '
        'of your school.',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'zakah-who-pays-who-receives',
    title: 'Zakah: Who Pays and Who Receives',
    category: 'Fiqh',
    image: '${_h}arabic_dacoration.png',
    excerpt:
        'The third pillar of Islam: the threshold, the rate, and the eight '
        'groups named in the Quran.',
    body: [
      ArticleParagraph(
        'Zakah is an obligatory share of wealth given each year by Muslims '
        'whose savings reach a minimum amount. The word means both '
        'purification and growth.',
      ),
      ArticleEvidence(
        'Take from their wealth a charity by which you purify them and cause '
            'them to grow.',
        'Surah At-Tawbah 9:103',
      ),
      ArticleHeading('Who must pay'),
      ArticleList([
        'A Muslim whose zakatable wealth reaches the nisab.',
        'The nisab for gold is commonly given as 85 grams, and for silver '
            '595 grams; cash and savings are measured against one of these.',
        'The wealth has been held for a full lunar year.',
        'The rate on gold, silver, cash and trade goods is 2.5%.',
      ]),
      ArticleHeading('Who receives it'),
      ArticleEvidence(
        'Zakah is only for the poor and the needy, those employed to collect '
            'it, those whose hearts are to be reconciled, freeing captives, those '
            'in debt, in the cause of Allah, and the stranded traveller.',
        'Surah At-Tawbah 9:60',
      ),
      ArticleParagraph(
        'Zakah cannot be given to one\'s own parents, children or spouse, '
        'whom one is already obliged to support. Calculations for crops, '
        'livestock and businesses have their own rules; ask a qualified '
        'scholar for your situation.',
      ),
      ArticleParagraph(
        'The Prophet ﷺ said that charity does not decrease wealth (Sahih '
        'Muslim 2588).',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'fasting-in-ramadan',
    title: 'Fasting in Ramadan: The Essentials',
    category: 'Fiqh',
    image: '${_h}lanten.png',
    excerpt:
        'Who must fast, what breaks the fast, who is excused, and how to make '
        'the most of the month.',
    body: [
      ArticleEvidence(
        'O you who believe, fasting has been prescribed for you as it was '
            'prescribed for those before you, so that you may become mindful of '
            'Allah.',
        'Surah Al-Baqarah 2:183',
      ),
      ArticleParagraph(
        'Fasting means refraining from food, drink and marital relations from '
        'true dawn until sunset, with the intention of fasting for Allah. It '
        'is obligatory on every adult, sane Muslim who is able.',
      ),
      ArticleHeading('Who is excused'),
      ArticleParagraph(
        'The sick and travellers may break the fast and make up the days '
        'later (2:184–185). Those unable to fast permanently, such as the '
        'very old, feed a poor person for each day. Women do not fast during '
        'menstruation or post-natal bleeding and make up the days.',
      ),
      ArticleHeading('What breaks the fast'),
      ArticleList([
        'Eating or drinking deliberately; if done out of forgetfulness, the '
            'fast continues (Sahih al-Bukhari 1933).',
        'Marital relations during the day.',
        'Deliberate vomiting.',
        'Menstruation or post-natal bleeding.',
      ]),
      ArticleHeading('Sunnahs of fasting'),
      ArticleList([
        'Eat suhoor: "Take suhoor, for in suhoor there is blessing" (Sahih '
            'al-Bukhari 1923).',
        'Break the fast promptly at sunset, ideally with dates.',
        'Guard the tongue from lies and arguments.',
        'Pray at night and read more Quran.',
      ]),
      ArticleEvidence(
        'Whoever fasts Ramadan out of faith and hoping for reward, his '
            'previous sins will be forgiven.',
        'Sahih al-Bukhari 38',
        isQuran: false,
      ),
    ],
  ),
  IslamicArticle(
    slug: 'hajj-and-umrah-overview',
    title: 'Hajj and Umrah: An Overview',
    category: 'Fiqh',
    image: '${_i}Kaaba.png',
    excerpt:
        'The pilgrimage once in a lifetime for those able, and the lesser '
        'pilgrimage that can be made any time.',
    body: [
      ArticleEvidence(
        'Pilgrimage to the House is a duty owed to Allah by people who are '
            'able to find a way there.',
        'Surah Aal Imran 3:97',
      ),
      ArticleParagraph(
        'Hajj is the fifth pillar of Islam, obligatory once in a lifetime on '
        'every adult Muslim who is physically and financially able. It takes '
        'place from the 8th to the 13th of Dhul-Hijjah.',
      ),
      ArticleHeading('The main rites of Hajj'),
      ArticleList([
        'Entering ihram with the intention, and the talbiyah.',
        'Standing at Arafah on the 9th: "Hajj is Arafah" (Jami\' at-Tirmidhi '
            '889).',
        'Spending the night at Muzdalifah.',
        'Stoning the Jamarat at Mina, the sacrifice, and shaving or '
            'trimming the hair.',
        'Tawaf al-Ifadah around the Kaaba and sa\'i between Safa and Marwah.',
      ]),
      ArticleHeading('Umrah'),
      ArticleParagraph(
        'Umrah can be done at any time of year. Its rites are ihram, tawaf, '
        'sa\'i, and shaving or trimming the hair.',
      ),
      ArticleEvidence(
        'An accepted Hajj has no reward except Paradise.',
        'Sahih al-Bukhari 1773; Sahih Muslim 1349',
        isQuran: false,
      ),
      ArticleParagraph(
        'Because the rites are detailed, pilgrims should study a reliable '
        'guide or travel with a knowledgeable group.',
      ),
    ],
  ),

  // ═══════════════════════════════ AKHLAQ ══════════════════════════════════
  IslamicArticle(
    slug: 'patience-sabr',
    title: 'Patience (Sabr): Half of Faith',
    category: 'Akhlaq',
    image: '${_h}tree_branch.png',
    excerpt:
        'Patience in obeying Allah, in avoiding sin, and in facing what He '
        'decrees, and the reward without measure.',
    body: [
      ArticleEvidence(
        'Only the patient will be given their reward without account.',
        'Surah Az-Zumar 39:10',
      ),
      ArticleParagraph(
        'Sabr means restraining oneself from despair and complaint, the '
        'tongue from objection, and the limbs from wrong. Scholars describe '
        'three kinds: patience in obeying Allah, patience in staying away '
        'from what He forbade, and patience with what He decrees.',
      ),
      ArticleHeading('Every situation is good for the believer'),
      ArticleEvidence(
        'How wonderful is the affair of the believer, for all of it is good. '
            'If something good happens he is grateful, and that is good for him. '
            'If harm befalls him he is patient, and that is good for him.',
        'Sahih Muslim 2999',
        isQuran: false,
      ),
      ArticleHeading('Patience at the first blow'),
      ArticleParagraph(
        'The Prophet ﷺ passed a woman crying at a grave and told her to fear '
        'Allah and be patient. He said that true patience is at the first '
        'shock (Sahih al-Bukhari 1283).',
      ),
      ArticleHeading('Building patience'),
      ArticleList([
        'Remember that hardship erases sins and raises rank.',
        'Say, "We belong to Allah and to Him we return" (2:156).',
        'Seek help through prayer (2:153).',
        'Remember the patience of the prophets.',
      ]),
    ],
  ),
  IslamicArticle(
    slug: 'honesty-and-truthfulness',
    title: 'Honesty and Truthfulness',
    category: 'Akhlaq',
    image: '${_h}flower.png',
    excerpt:
        'Truthfulness leads to righteousness and righteousness to Paradise. '
        'Honesty in speech, trade and trust.',
    body: [
      ArticleEvidence(
        'O you who believe, fear Allah and be with the truthful.',
        'Surah At-Tawbah 9:119',
      ),
      ArticleEvidence(
        'Truthfulness leads to righteousness, and righteousness leads to '
            'Paradise. A man keeps telling the truth until he is recorded with '
            'Allah as truthful. Lying leads to wickedness, and wickedness leads '
            'to the Fire.',
        'Sahih al-Bukhari 6094; Sahih Muslim 2607',
        isQuran: false,
      ),
      ArticleHeading('Signs of hypocrisy'),
      ArticleParagraph(
        'The Prophet ﷺ said the signs of a hypocrite are three: when he '
        'speaks he lies, when he promises he breaks it, and when he is '
        'trusted he betrays (Sahih al-Bukhari 33).',
      ),
      ArticleHeading('Honesty in trade'),
      ArticleParagraph(
        'He said buyer and seller are blessed in their deal if they are '
        'truthful and make things clear, and the blessing is removed if they '
        'hide and lie (Sahih al-Bukhari 2079). He also said, "Whoever '
        'cheats us is not one of us" (Sahih Muslim 102).',
      ),
      ArticleHeading('In daily life'),
      ArticleList([
        'Do not exaggerate or lie in jokes.',
        'Keep promises and appointments.',
        'Return what is entrusted to you, including secrets.',
        'Be honest in exams, work hours and reports.',
      ]),
    ],
  ),
  IslamicArticle(
    slug: 'gratitude-shukr',
    title: 'Gratitude (Shukr)',
    category: 'Akhlaq',
    image: '${_i}tasbih beads.png',
    excerpt:
        'If you are grateful, Allah will give you more. Gratitude in the '
        'heart, on the tongue and in action.',
    body: [
      ArticleEvidence(
        'If you are grateful, I will surely increase you.',
        'Surah Ibrahim 14:7',
      ),
      ArticleParagraph(
        'Shukr is recognising that every blessing comes from Allah, praising '
        'Him for it, and using it in ways that please Him. It lives in the '
        'heart, on the tongue and in action.',
      ),
      ArticleHeading('Look at those below you'),
      ArticleEvidence(
        'Look at those below you and do not look at those above you, for that '
            'is more likely to keep you from belittling the blessings of Allah.',
        'Sahih Muslim 2963',
        isQuran: false,
      ),
      ArticleHeading('Thanking people'),
      ArticleParagraph(
        'The Prophet ﷺ said that whoever does not thank people has not '
        'thanked Allah (Sunan Abi Dawud 4811). Saying "Jazak Allahu khayran" '
        'and returning kindness is part of gratitude.',
      ),
      ArticleHeading('Habits of the grateful'),
      ArticleList([
        'Begin and end the day with "Alhamdulillah".',
        'Praise Allah after eating and drinking.',
        'Use health, time and wealth in obedience.',
        'Remember that the Prophet ﷺ prayed at night until his feet swelled '
            'and said, "Should I not be a grateful servant?" (Sahih '
            'al-Bukhari 4837).',
      ]),
    ],
  ),

  // ═════════════════════════ FAMILY & SOCIETY ══════════════════════════════
  IslamicArticle(
    slug: 'rights-of-parents',
    title: 'The Rights of Parents',
    category: 'Family & Society',
    image: '${_h}flower.png',
    excerpt:
        'Kindness to parents comes straight after worship of Allah. What the '
        'Quran and Sunnah ask of children.',
    body: [
      ArticleEvidence(
        'Your Lord has decreed that you worship none but Him, and that you be '
            'good to parents. If one or both reach old age with you, do not say '
            'to them "uff", nor repel them, but speak to them a noble word.',
        'Surah Al-Isra 17:23',
      ),
      ArticleHeading('The mother first'),
      ArticleParagraph(
        'A man asked who most deserved his good company. The Prophet ﷺ said, '
        '"Your mother", three times, and then "your father" (Sahih '
        'al-Bukhari 5971; Sahih Muslim 2548). The Quran recalls that she '
        'carried the child in weakness upon weakness (Luqman 31:14).',
      ),
      ArticleHeading('Even when they differ in faith'),
      ArticleParagraph(
        'If parents push a child to associate partners with Allah, he does '
        'not obey them in that, but still keeps their company in this world '
        'with kindness (Luqman 31:15).',
      ),
      ArticleHeading('What kindness includes'),
      ArticleList([
        'Speaking gently and never with irritation.',
        'Providing for them when they are in need.',
        'Visiting, calling and spending time with them.',
        'Praying for them: "My Lord, have mercy on them as they raised me '
            'when I was small" (17:24).',
        'After their death: praying for them, giving charity on their '
            'behalf, keeping their ties and honouring their friends.',
      ]),
    ],
  ),
  IslamicArticle(
    slug: 'raising-children-in-islam',
    title: 'Raising Children in Islam',
    category: 'Family & Society',
    image: '${_h}tree_branch.png',
    excerpt:
        'Luqman\'s advice to his son and the Prophet\'s ﷺ example: teaching '
        'faith, prayer and character with mercy.',
    body: [
      ArticleParagraph(
        'Children are a trust from Allah. Parents are responsible for their '
        'bodies, minds and souls, and the Quran gives a model of loving '
        'instruction in the advice of Luqman to his son.',
      ),
      ArticleEvidence(
        'O you who believe, protect yourselves and your families from a Fire.',
        'Surah At-Tahrim 66:6',
      ),
      ArticleHeading('Luqman\'s advice'),
      ArticleList([
        'Do not associate anything with Allah (31:13).',
        'Know that Allah sees even a mustard seed\'s weight (31:16).',
        'Establish prayer, enjoin good, forbid evil and be patient (31:17).',
        'Do not turn your cheek in arrogance or walk proudly (31:18).',
        'Be moderate in your pace and lower your voice (31:19).',
      ]),
      ArticleHeading('Teaching prayer'),
      ArticleParagraph(
        'The Prophet ﷺ said to teach children the prayer at seven (Sunan Abi '
        'Dawud 495). Starting gently and early makes it part of their life.',
      ),
      ArticleHeading('Mercy'),
      ArticleParagraph(
        'He kissed his grandson al-Hasan, and when a man said he had ten '
        'children and had never kissed one, the Prophet ﷺ said, "Whoever does '
        'not show mercy will not be shown mercy" (Sahih al-Bukhari 5997).',
      ),
      ArticleHeading('Practical tips'),
      ArticleList([
        'Be the example: children copy what they see.',
        'Treat children fairly, including in gifts.',
        'Make Islam joyful: stories of the prophets, Eid, praying together.',
        'Explain reasons as they grow, and listen to their questions.',
      ]),
    ],
  ),
  IslamicArticle(
    slug: 'rights-of-neighbours',
    title: 'The Rights of Neighbours',
    category: 'Family & Society',
    image: '${_h}mosque.png',
    excerpt:
        'Jibril kept advising the Prophet ﷺ about the neighbour. How Islam '
        'builds good streets and communities.',
    body: [
      ArticleEvidence(
        'Worship Allah and associate nothing with Him, and be good to parents, '
            'relatives, orphans, the needy, the near neighbour, the distant '
            'neighbour and the companion at your side.',
        'Surah An-Nisa 4:36',
      ),
      ArticleEvidence(
        'Jibril kept advising me about the neighbour until I thought he would '
            'make him an heir.',
        'Sahih al-Bukhari 6014; Sahih Muslim 2624',
        isQuran: false,
      ),
      ArticleHeading('Faith and the neighbour'),
      ArticleParagraph(
        'The Prophet ﷺ said that whoever believes in Allah and the Last Day '
        'should honour his neighbour (Sahih al-Bukhari 6019). He also swore '
        'that a person does not truly believe if his neighbour is not safe '
        'from his harm (Sahih al-Bukhari 6016).',
      ),
      ArticleHeading('Simple ways to honour neighbours'),
      ArticleList([
        'Greet them and ask about them.',
        'Share food: the Prophet ﷺ told Abu Dharr to add water to his stew '
            'and give some to his neighbours (Sahih Muslim 2625).',
        'Avoid noise, blocking paths, and anything that disturbs them.',
        'Visit them when they are ill and help in emergencies.',
        'Be good to neighbours of every faith.',
      ]),
    ],
  ),
  IslamicArticle(
    slug: 'marriage-in-islam',
    title: 'Marriage in Islam',
    category: 'Family & Society',
    image: '${_h}arabic_Entrance.png',
    excerpt:
        'A sacred contract of companionship and mercy: choosing a spouse, '
        'mahr and living together in kindness.',
    body: [
      ArticleParagraph(
        'Marriage in Islam is a contract between a man and a woman made '
        'before witnesses, with the consent of both and the involvement of '
        'the bride\'s guardian, and with a mahr given to the wife.',
      ),
      ArticleHeading('Choosing a spouse'),
      ArticleEvidence(
        'A woman is married for four things: her wealth, her lineage, her '
            'beauty and her religion. Choose the one with religion and you will '
            'prosper.',
        'Sahih al-Bukhari 5090; Sahih Muslim 1466',
        isQuran: false,
      ),
      ArticleHeading('Mahr'),
      ArticleEvidence(
        'And give the women their mahr as a gift.',
        'Surah An-Nisa 4:4',
      ),
      ArticleParagraph(
        'The mahr belongs to the wife. It can be large or small; the Sunnah '
        'encourages making marriage easy.',
      ),
      ArticleHeading('Living together'),
      ArticleEvidence('And live with them in kindness.', 'Surah An-Nisa 4:19'),
      ArticleParagraph(
        'The Quran describes spouses as garments for one another (Al-Baqarah '
        '2:187): each covers, comforts and protects the other. The Prophet ﷺ '
        'said, "The most complete of the believers in faith are those best in '
        'character, and the best of you are the best to their wives" '
        "(Jami' at-Tirmidhi 1162).",
      ),
    ],
  ),

  // ═══════════════════════════ ISLAMIC HISTORY ═════════════════════════════
  IslamicArticle(
    slug: 'the-rightly-guided-caliphs',
    title: 'The Rightly Guided Caliphs',
    category: 'Islamic History',
    image: '${_h}mosque.png',
    excerpt:
        'Abu Bakr, Umar, Uthman and Ali: the thirty years after the Prophet ﷺ.',
    body: [
      ArticleEvidence(
        'Hold to my Sunnah and the Sunnah of the rightly guided caliphs after '
            'me.',
        'Sunan Abi Dawud 4607',
        isQuran: false,
      ),
      ArticleHeading('Abu Bakr as-Siddiq (632–634 CE)'),
      ArticleParagraph(
        'The Prophet\'s ﷺ closest companion held the community together after '
        'his death, confronted the apostasy and those who refused zakah, and '
        'ordered the first collection of the Quran into one copy.',
      ),
      ArticleHeading('Umar ibn al-Khattab (634–644 CE)'),
      ArticleParagraph(
        'Known for justice, he oversaw the spread of Islam into Syria, Iraq '
        'and Egypt, organised the state\'s administration and treasury, and '
        'began the Hijri calendar.',
      ),
      ArticleHeading('Uthman ibn Affan (644–656 CE)'),
      ArticleParagraph(
        'Generous and modest, he had standard copies of the Quran prepared '
        'and sent to the main cities, so all Muslims would recite from the '
        'same text.',
      ),
      ArticleHeading('Ali ibn Abi Talib (656–661 CE)'),
      ArticleParagraph(
        'The Prophet\'s ﷺ cousin and son-in-law, famed for knowledge and '
        'courage, led the community through a time of civil strife.',
      ),
      ArticleParagraph(
        'Their era is remembered for consultation, accountability of rulers '
        'and care for the poor, ideals Muslims still look to.',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'compilation-of-the-quran',
    title: 'How the Quran Was Compiled',
    category: 'Islamic History',
    image: '${_h}quran.png',
    excerpt:
        'From memorisation and written fragments to one book: the work of '
        'Abu Bakr, Zayd ibn Thabit and Uthman.',
    body: [
      ArticleEvidence(
        'Indeed, it is We who sent down the Reminder, and indeed We will be '
            'its guardian.',
        'Surah Al-Hijr 15:9',
      ),
      ArticleHeading('In the Prophet\'s ﷺ lifetime'),
      ArticleParagraph(
        'The Quran was revealed over about 23 years. Companions memorised it '
        'and scribes such as Zayd ibn Thabit wrote it on parchment, bones and '
        'palm leaves as the Prophet ﷺ dictated, in the order he taught.',
      ),
      ArticleHeading('Abu Bakr\'s collection'),
      ArticleParagraph(
        'After many reciters were killed at the Battle of Yamamah, Umar urged '
        'Abu Bakr to collect the Quran. Abu Bakr assigned Zayd ibn Thabit, '
        'who gathered it from the written pieces and the memories of men, '
        'into one manuscript (Sahih al-Bukhari 4986).',
      ),
      ArticleHeading('Uthman\'s copies'),
      ArticleParagraph(
        'As Islam spread, differences in recitation appeared among new '
        'Muslims. Uthman had copies prepared from Abu Bakr\'s manuscript and '
        'sent to the major cities (Sahih al-Bukhari 4987). The Quran recited '
        'today is that same text.',
      ),
      ArticleParagraph(
        'Alongside the written copies, the Quran has always been preserved '
        'by memory: in every generation, many people have learned all of it '
        'by heart.',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'golden-age-of-muslim-scholarship',
    title: 'The Golden Age of Muslim Scholarship',
    category: 'Islamic History',
    image: '${_h}arabic_dacoration.png',
    excerpt:
        'Baghdad\'s House of Wisdom, algebra, medicine and optics: how faith '
        'inspired learning.',
    body: [
      ArticleParagraph(
        'From the 8th century onward, cities such as Baghdad, Cordoba and '
        'Cairo became great centres of learning. Scholars translated, '
        'preserved and advanced the knowledge of earlier civilisations.',
      ),
      ArticleHeading('Why Muslims pursued knowledge'),
      ArticleParagraph(
        'The first word revealed was "Read" (96:1). The Quran repeatedly calls '
        'on people to reflect on the heavens, the earth and themselves '
        '(Aal Imran 3:190–191), and the Prophet ﷺ made seeking knowledge an '
        'obligation (Sunan Ibn Majah 224).',
      ),
      ArticleEvidence(
        'Indeed, in the creation of the heavens and the earth and the '
        'alternation of night and day are signs for people of understanding.',
        'Surah Aal Imran 3:190',
      ),
      ArticleHeading('A few of its scholars'),
      ArticleList([
        'Muhammad ibn Musa al-Khwarizmi, whose book on calculation gave us '
            'the word algebra.',
        'Ibn Sina (Avicenna), whose Canon of Medicine was studied for '
            'centuries.',
        'Ibn al-Haytham, a pioneer of optics and experimental method.',
        'Al-Biruni, astronomer and geographer.',
      ]),
      ArticleHeading('Religious sciences too'),
      ArticleParagraph(
        'The same era produced the great hadith collections of al-Bukhari '
        'and Muslim, and the founders of the four schools of law. Learning in '
        'religion and learning about the world grew side by side.',
      ),
    ],
  ),

  // ═════════════════════════ CONTEMPORARY ISSUES ═══════════════════════════
  IslamicArticle(
    slug: 'halal-earning-and-riba',
    title: 'Halal Earning and the Prohibition of Riba',
    category: 'Contemporary Issues',
    image: '${_h}arabic_Entrance.png',
    excerpt:
        'Allah is pure and accepts only what is pure. Earning lawfully and '
        'avoiding interest.',
    body: [
      ArticleEvidence(
        'Allah is pure and accepts only what is pure.',
        'Sahih Muslim 1015',
        isQuran: false,
      ),
      ArticleParagraph(
        'In the same hadith the Prophet ﷺ mentioned a traveller, dishevelled '
        'and dusty, raising his hands to the sky in prayer while his food, '
        'drink and clothing were unlawful: how could he be answered? Lawful '
        'income is a condition for accepted supplication.',
      ),
      ArticleHeading('Riba'),
      ArticleEvidence(
        'Allah has permitted trade and forbidden riba.',
        'Surah Al-Baqarah 2:275',
      ),
      ArticleParagraph(
        'Riba is interest on loans and certain unequal exchanges. The '
        'Prophet ﷺ cursed the one who consumes it, the one who pays it, the '
        'one who writes it and its two witnesses (Sahih Muslim 1598).',
      ),
      ArticleHeading('Principles of halal business'),
      ArticleList([
        'Honesty about goods and their defects.',
        'No cheating in weights and measures (Al-Mutaffifin 83:1–3).',
        'No dealing in what is forbidden.',
        'Avoid excessive uncertainty (gharar) in contracts.',
        'Pay workers their wages promptly.',
      ]),
      ArticleParagraph(
        'Modern banking, insurance and investing raise detailed questions. '
        'Seek out Islamic finance options and the advice of scholars who '
        'specialise in it.',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'faith-and-mental-wellbeing',
    title: 'Faith and Mental Wellbeing',
    category: 'Contemporary Issues',
    image: '${_h}flower.png',
    excerpt:
        'Hearts find rest in the remembrance of Allah, and seeking treatment '
        'is part of the Sunnah.',
    body: [
      ArticleEvidence(
        'Verily, in the remembrance of Allah do hearts find rest.',
        'Surah Ar-Ra\'d 13:28',
      ),
      ArticleParagraph(
        'Islam speaks to the whole person. Prayer, remembrance, supplication '
        'and community bring calm and meaning, and the Quran repeatedly '
        'reassures believers in times of distress.',
      ),
      ArticleEvidence(
        'For indeed, with hardship comes ease. Indeed, with hardship comes '
            'ease.',
        'Surah Ash-Sharh 94:5–6',
      ),
      ArticleHeading('Treatment is part of faith'),
      ArticleParagraph(
        'The Prophet ﷺ said that Allah has not sent down any disease without '
        'also sending down its cure (Sahih al-Bukhari 5678). Anxiety and '
        'depression are real conditions; seeing a doctor or therapist is not '
        'a lack of faith, just as treating a broken arm is not.',
      ),
      ArticleHeading('The Prophet\'s ﷺ supplication for distress'),
      ArticleParagraph(
        'He used to seek refuge in Allah from worry and grief, weakness and '
        'laziness, miserliness and cowardice, the burden of debt and being '
        'overpowered by men (Sahih al-Bukhari 6369).',
      ),
      ArticleHeading('Helpful habits'),
      ArticleList([
        'Keep the five prayers; they give the day structure.',
        'Talk to trusted family, friends or a professional.',
        'Sleep, eat and move well: the body has a right over you.',
        'Limit what drains you, including endless scrolling.',
      ]),
    ],
  ),
  IslamicArticle(
    slug: 'caring-for-the-environment',
    title: 'Caring for the Environment',
    category: 'Contemporary Issues',
    image: '${_h}trees.png',
    excerpt:
        'Humans as trustees of the earth: no waste, planting trees and mercy '
        'to animals.',
    body: [
      ArticleEvidence(
        'It is He who has made you successors on the earth.',
        'Surah Al-An\'am 6:165',
      ),
      ArticleParagraph(
        'Humans are entrusted with the earth, not its owners. The Quran warns '
        'that corruption has appeared on land and sea because of what '
        'people\'s hands have earned (Ar-Rum 30:41).',
      ),
      ArticleHeading('Do not waste'),
      ArticleEvidence(
        'Eat and drink, but do not waste. Indeed, He does not like the '
            'wasteful.',
        'Surah Al-A\'raf 7:31',
      ),
      ArticleHeading('Planting is charity'),
      ArticleParagraph(
        'The Prophet ﷺ said that no Muslim plants a tree or sows a crop and '
        'a bird, a person or an animal eats from it, except that it is '
        'charity for him (Sahih al-Bukhari 2320; Sahih Muslim 1553).',
      ),
      ArticleHeading('Mercy to animals'),
      ArticleParagraph(
        'He told of a man forgiven for giving water to a thirsty dog (Sahih '
        'al-Bukhari 2363) and a woman punished for starving a cat (Sahih '
        'al-Bukhari 3482).',
      ),
      ArticleHeading('In practice'),
      ArticleList([
        'Use water carefully, even in wudu.',
        'Avoid wasting food and buy what you need.',
        'Plant trees and look after green spaces.',
        'Treat animals kindly and never cause them needless harm.',
      ]),
    ],
  ),
  IslamicArticle(
    slug: 'social-media-etiquette',
    title: 'Islamic Etiquette for Social Media',
    category: 'Contemporary Issues',
    image: '${_i}AI orb.png',
    excerpt:
        'Verify before sharing, speak good or stay silent, and guard your '
        'eyes and time.',
    body: [
      ArticleEvidence(
        'Whoever believes in Allah and the Last Day, let him speak good or '
            'remain silent.',
        'Sahih al-Bukhari 6018; Sahih Muslim 47',
        isQuran: false,
      ),
      ArticleHeading('Verify before you share'),
      ArticleEvidence(
        'It is enough of a lie for a person to narrate everything he hears.',
        'Sahih Muslim 5',
        isQuran: false,
      ),
      ArticleParagraph(
        'Surah Al-Hujurat commands believers to verify news (49:6). Forwarding '
        'unchecked claims, including false hadith, spreads harm.',
      ),
      ArticleHeading('No mockery or backbiting'),
      ArticleParagraph(
        'The same surah forbids mocking others, insulting nicknames, '
        'suspicion, spying and backbiting (49:11–12). Comments sections are '
        'not exempt: every word is recorded (50:18).',
      ),
      ArticleHeading('Guard your eyes and time'),
      ArticleParagraph(
        'The command to lower the gaze (An-Nur 24:30–31) applies to screens '
        'too. The Prophet ﷺ said that two blessings many people waste are '
        'health and free time (Sahih al-Bukhari 6412).',
      ),
      ArticleHeading('Use it for good'),
      ArticleList([
        'Share beneficial knowledge with its source.',
        'Keep in touch with family and friends.',
        'Be the same person online as offline.',
        'Set limits: a time to log off, and no phones in prayer.',
      ]),
    ],
  ),

  // ═══════════════════════════ DR. ISRAR AHMED ═════════════════════════════
  IslamicArticle(
    slug: 'dr-israr-ahmed-life-and-mission',
    title: 'Dr. Israr Ahmed: Life and Mission',
    category: 'Dr. Israr Ahmed',
    featured: false,
    image: '${_i}Holy Quran.png',
    excerpt:
        'The doctor who devoted his life to the Quran: his life, the '
        'institutions he founded and his message.',
    body: [
      ArticleParagraph(
        'Dr. Israr Ahmed (1932–2010) was one of the most influential Islamic '
        'scholars of the Indian subcontinent in the twentieth century. He was '
        'born in Hisar in British India and moved to Pakistan after '
        'partition.',
      ),
      ArticleHeading('From medicine to the Quran'),
      ArticleParagraph(
        'He qualified as a doctor from King Edward Medical College, Lahore, '
        'and later earned a master\'s degree in Islamic Studies from the '
        'University of Karachi. He eventually left medical practice to give '
        'his full time to teaching the Quran.',
      ),
      ArticleHeading('Institutions he founded'),
      ArticleList([
        'Markazi Anjuman Khuddam-ul-Quran, Lahore (1972), to spread the '
            'learning and teaching of the Quran.',
        'The Quran Academy, Lahore, for courses in Arabic and Quranic '
            'studies.',
        'Tanzeem-e-Islami (1975), an organisation working for the '
            'establishment of the deen.',
      ]),
      ArticleEvidence(
        'And We have certainly made the Quran easy to remember, so is there '
        'anyone who will take heed?',
        'Surah Al-Qamar 54:17',
      ),
      ArticleHeading('His message'),
      ArticleParagraph(
        'His central theme was that Muslims must return to the Quran: '
        'believe in it, read it, understand it, act on it and convey it. His '
        'lectures in Urdu, especially his complete translation and '
        'explanation of the Quran (Dawrah-e-Tarjuma-e-Quran), reached '
        'millions through television, audio and video.',
      ),
      ArticleParagraph(
        'He passed away in Lahore in April 2010. The articles in this section '
        'introduce some of his best-known books. His books and lectures are '
        'published by Markazi Anjuman Khuddam-ul-Quran, and Tanzeem-e-Islami '
        '(tanzeem.org) lists them.',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'bayan-ul-quran-dr-israr-ahmed',
    title: 'Book: Bayan-ul-Quran',
    category: 'Dr. Israr Ahmed',
    image: '${_h}quran.png',
    excerpt:
        'Dr. Israr Ahmed\'s Urdu tafseer of the whole Quran, prepared from his '
        'translation-and-explanation lectures. Read it in the Ask Iman '
        'Tafseer tab.',
    body: [
      ArticleParagraph(
        'Bayan-ul-Quran is Dr. Israr Ahmed\'s commentary on the entire Quran '
        'in Urdu. It was prepared from his lectures in which he translated '
        'and explained the Quran from beginning to end, and it is published '
        'in several volumes.',
      ),
      ArticleHeading('What makes it distinctive'),
      ArticleList([
        'Clear, spoken Urdu aimed at educated readers who are not trained in '
            'Arabic.',
        'Attention to the connection between surahs and between groups of '
            'ayahs.',
        'Emphasis on how the Quran addresses the individual, the family and '
            'society today.',
        'Frequent reference to the classical commentators.',
      ]),
      ArticleEvidence(
        'Do they not reflect upon the Quran, or are there locks upon their '
        'hearts?',
        'Surah Muhammad 47:24',
      ),
      ArticleHeading('Read it on Ask Iman'),
      ArticleParagraph(
        'Bayan-ul-Quran is available in the Tafseer section of Ask Iman, on '
        'the website and in the app. Open Quran → Tafseer and choose '
        '"Bayan-ul-Quran", then pick any surah. The text comes from the '
        'Quran.com tafsir library.',
      ),
      ArticleParagraph(
        'As with any tafseer, it is best read slowly, a passage at a time, '
        'alongside the Arabic text and a translation.',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'obligations-muslims-owe-to-the-quran',
    title: 'Book: The Obligations Muslims Owe to the Quran',
    category: 'Dr. Israr Ahmed',
    image: '${_i}Holy Quran.png',
    excerpt:
        '"Musalmanon par Quran-e-Majeed ke Huqooq": five duties every Muslim '
        'has towards the Book of Allah.',
    body: [
      ArticleParagraph(
        'This short book, Musalmanon par Quran-e-Majeed ke Huqooq, is one of '
        'Dr. Israr Ahmed\'s most widely read works and has been translated '
        'into English and other languages. It argues that the decline of '
        'Muslims is tied to their neglect of the Quran.',
      ),
      ArticleHeading('The five obligations'),
      ArticleList([
        'To believe in it (iman): with full conviction that it is the word of '
            'Allah.',
        'To read it (tilawah): regularly and correctly.',
        'To understand it (tadhakkur and tadabbur): to reflect on its '
            'meaning.',
        'To act on it (amal): to make it the guide of one\'s life.',
        'To convey it (tabligh): to teach it and invite others to it.',
      ]),
      ArticleEvidence(
        'This is a blessed Book which We have revealed to you, so that they '
            'may reflect upon its ayahs and that people of understanding may '
            'take heed.',
        'Surah Sad 38:29',
      ),
      ArticleEvidence(
        'The best of you are those who learn the Quran and teach it.',
        'Sahih al-Bukhari 5027',
        isQuran: false,
      ),
      ArticleParagraph(
        'The book is short enough to read in one sitting, and is often used '
        'as an introduction to his thought.',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'way-to-salvation-surah-al-asr',
    title: 'Book: The Way to Salvation (Rah-e-Nijat)',
    category: 'Dr. Israr Ahmed',
    image: '${_h}tree_branch.png',
    excerpt:
        'A study of Surah Al-Asr: the four conditions the Quran gives for '
        'escaping loss.',
    body: [
      ArticleParagraph(
        'In Rah-e-Nijat: Surah Al-Asr ki Roshni Mein ("The Way to Salvation '
        'in the Light of Surah Al-Asr"), Dr. Israr Ahmed takes the three '
        'ayahs of Surah Al-Asr as a complete outline of what Islam asks of a '
        'person.',
      ),
      ArticleEvidence(
        'By time, indeed mankind is in loss, except those who believe, do '
            'righteous deeds, and advise one another to truth and advise one '
            'another to patience.',
        'Surah Al-Asr 103:1–3',
      ),
      ArticleHeading('The four conditions'),
      ArticleList([
        'Iman: real conviction, not inherited labels.',
        'Amal salih: righteous deeds in every area of life.',
        'Tawasi bil-haqq: calling one another to the truth.',
        'Tawasi bis-sabr: standing firm together through the hardship that '
            'calling to the truth brings.',
      ]),
      ArticleParagraph(
        'He argues that the last two conditions cannot be fulfilled alone, '
        'and so the believer needs to join with others in working for the '
        'truth. This idea runs through much of his later work.',
      ),
      ArticleParagraph(
        'See also our article "Surah Al-Asr: The Path to Success" in '
        'Quranic Reflections.',
      ),
    ],
  ),
  IslamicArticle(
    slug: 'islamic-renaissance-the-real-task',
    title: 'Book: Islamic Renaissance, the Real Task Ahead',
    category: 'Dr. Israr Ahmed',
    image: '${_h}mosque.png',
    excerpt:
        '"Islam ki Nishat-e-Saniya: Karne ka Asal Kaam": why revival must '
        'begin with renewing faith through the Quran.',
    body: [
      ArticleParagraph(
        'In Islam ki Nishat-e-Saniya: Karne ka Asal Kaam ("The Renaissance of '
        'Islam: The Real Task to Be Done"), Dr. Israr Ahmed asks what a true '
        'revival of the ummah requires.',
      ),
      ArticleHeading('His argument'),
      ArticleParagraph(
        'He argues that political and social efforts cannot succeed unless '
        'they rest on living faith. In his view, the most urgent task is to '
        'renew iman, especially among educated Muslims, by presenting the '
        'Quran in a way that speaks to modern minds.',
      ),
      ArticleHeading('From idea to institutions'),
      ArticleParagraph(
        'He called for centres where the Quran would be taught at a high '
        'level alongside Arabic. The Quran Academy in Lahore and the '
        'Anjuman Khuddam-ul-Quran grew out of this vision.',
      ),
      ArticleEvidence(
        'Indeed, Allah will not change the condition of a people until they '
            'change what is in themselves.',
        'Surah Ar-Ra\'d 13:11',
      ),
      ArticleParagraph(
        'The book is short and is often read together with "The Obligations '
        'Muslims Owe to the Quran" as an introduction to his programme.',
      ),
    ],
  ),
];
