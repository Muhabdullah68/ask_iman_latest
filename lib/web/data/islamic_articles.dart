// lib/web/data/islamic_articles.dart
// ─────────────────────────────────────────────────────────────────────────────
// Islamic Studies articles shown on the website.
//
// Every Quran quotation gives surah:ayah and every hadith names its collection
// (and number where it is well established), so a reader can check the source.
// English renderings of ayahs convey the meaning; they are not the Quran
// itself.
// ─────────────────────────────────────────────────────────────────────────────

import 'islamic_articles_more.dart';

/// One block of an article body.
sealed class ArticleBlock {
  const ArticleBlock();
}

class ArticleHeading extends ArticleBlock {
  const ArticleHeading(this.text);
  final String text;
}

class ArticleParagraph extends ArticleBlock {
  const ArticleParagraph(this.text);
  final String text;
}

/// A quoted ayah or hadith with its reference.
class ArticleEvidence extends ArticleBlock {
  const ArticleEvidence(this.text, this.reference, {this.isQuran = true});
  final String text;
  final String reference;
  final bool isQuran;
}

class ArticleList extends ArticleBlock {
  const ArticleList(this.items);
  final List<String> items;
}

class IslamicArticle {
  const IslamicArticle({
    required this.slug,
    required this.title,
    required this.category,
    required this.excerpt,
    required this.image,
    required this.body,
    this.featured = false,
  });

  final String slug;
  final String title;
  final String category;
  final String excerpt;
  final String image;
  final List<ArticleBlock> body;
  final bool featured;

  /// Lower-case title, category, excerpt and body, for search.
  String get searchText => [
    title,
    category,
    excerpt,
    for (final b in body)
      switch (b) {
        ArticleHeading(:final text) => text,
        ArticleParagraph(:final text) => text,
        ArticleEvidence(:final text, :final reference) => '$text $reference',
        ArticleList(:final items) => items.join(' '),
      },
  ].join(' ').toLowerCase();

  /// Reading time at about 200 words a minute.
  int get minutes {
    var words = 0;
    for (final b in body) {
      final t = switch (b) {
        ArticleHeading(:final text) => text,
        ArticleParagraph(:final text) => text,
        ArticleEvidence(:final text) => text,
        ArticleList(:final items) => items.join(' '),
      };
      words += t.split(RegExp(r'\s+')).length;
    }
    return (words / 200).ceil().clamp(1, 60);
  }
}

class IslamicArticles {
  IslamicArticles._();

  static const categories = <String>[
    'Aqeedah',
    'Seerah',
    'Fiqh',
    'Akhlaq',
    'Family & Society',
    'Islamic History',
    'Quranic Reflections',
    'Contemporary Issues',
    'Dr. Israr Ahmed',
  ];

  static IslamicArticle? bySlug(String slug) {
    for (final a in all) {
      if (a.slug == slug) return a;
    }
    return null;
  }

  static List<IslamicArticle> inCategory(String? category) =>
      category == null || category.isEmpty
      ? all
      : all.where((a) => a.category == category).toList();

  static List<IslamicArticle> get featured =>
      all.where((a) => a.featured).toList();

  /// The newest article from each category, then the rest, newest first,
  /// so the list mixes topics instead of showing one category.
  static List<IslamicArticle> get latest {
    final newest = all.reversed.where((a) => !a.featured).toList();
    final firsts = <IslamicArticle>[];
    final seen = <String>{};
    for (final a in newest) {
      if (seen.add(a.category)) firsts.add(a);
    }
    return [...firsts, ...newest.where((a) => !firsts.contains(a))];
  }

  static final all = <IslamicArticle>[..._core, ...moreArticles];

  static const _img = 'assets/web_assets/home_page/';

  static const _core = <IslamicArticle>[
    // ── Aqeedah ──────────────────────────────────────────────────────────────
    IslamicArticle(
      slug: 'meaning-and-importance-of-tawhid',
      title: 'The Meaning and Importance of Tawhid',
      category: 'Aqeedah',
      featured: true,
      image: '${_img}mosque.png',
      excerpt:
          'Tawhid, the Oneness of Allah, is the first pillar of belief and the '
          'message every prophet brought. Here is what it means and why it '
          'shapes every part of a Muslim\'s life.',
      body: [
        ArticleParagraph(
          'Tawhid means affirming that Allah is One: one in His lordship, one '
          'in His right to be worshipped, and unique in His names and '
          'attributes. It is the first thing a person declares on entering '
          'Islam, "There is no god but Allah", and it is the foundation on '
          'which every other belief and act of worship rests.',
        ),
        ArticleEvidence(
          'Say: He is Allah, the One. Allah, the Eternal Refuge. He neither '
              'begets nor is born, and there is none comparable to Him.',
          'Surah Al-Ikhlas 112:1–4',
        ),
        ArticleHeading('Three aspects scholars describe'),
        ArticleList([
          'Tawhid ar-Rububiyyah: Allah alone creates, sustains, provides and '
              'governs everything that exists.',
          'Tawhid al-Uluhiyyah: Allah alone deserves worship. Prayer, '
              'supplication, sacrifice, hope and reliance are directed to Him '
              'and no one else.',
          'Tawhid al-Asma wa as-Sifat: Allah is described as He described '
              'Himself and as His Messenger ﷺ described Him, without denying '
              'His attributes or likening them to creation.',
        ]),
        ArticleHeading('Why it matters'),
        ArticleParagraph(
          'The Quran explains that worship is the very purpose of human '
          'creation. Tawhid gives that worship its direction: it is offered '
          'only to the One who deserves it.',
        ),
        ArticleEvidence(
          'I did not create jinn and mankind except to worship Me.',
          'Surah Adh-Dhariyat 51:56',
        ),
        ArticleParagraph(
          'The Prophet ﷺ asked Mu\'adh ibn Jabal whether he knew the right of '
          'Allah over His servants and their right over Him. He then explained '
          'that Allah\'s right is that they worship Him and associate nothing '
          'with Him, and their right is that He will not punish those who '
          'associate nothing with Him.',
        ),
        ArticleEvidence(
          'The right of Allah upon His servants is that they worship Him and '
              'do not associate anything with Him.',
          'Sahih al-Bukhari 2856; Sahih Muslim 30',
          isQuran: false,
        ),
        ArticleHeading('Tawhid in daily life'),
        ArticleParagraph(
          'Living by Tawhid frees the heart. A believer who knows that Allah '
          'alone brings benefit and harm does not humiliate himself before '
          'people, does not despair when means fail, and does not become '
          'arrogant when they succeed. Ayat al-Kursi (Al-Baqarah 2:255), '
          'which the Prophet ﷺ called the greatest ayah in the Quran (Sahih '
          'Muslim 810), is a complete lesson in who Allah is: Ever-Living, '
          'Self-Sustaining, never tired, and knowing all things.',
        ),
        ArticleParagraph(
          'The opposite of Tawhid is shirk, directing worship to anything '
          'besides Allah. The Quran warns that it is the one sin Allah does '
          'not forgive if a person dies upon it (An-Nisa 4:48), which is why '
          'learning Tawhid is the first duty of every Muslim.',
        ),
      ],
    ),

    // ── Quranic Reflections ─────────────────────────────────────────────────
    IslamicArticle(
      slug: 'lessons-from-surah-al-baqarah',
      title: 'Lessons from Surah Al-Baqarah for Daily Life',
      category: 'Quranic Reflections',
      featured: true,
      image: '${_img}quran.png',
      excerpt:
          'The longest surah of the Quran is also one of its most practical. '
          'Seven of its lessons for patience, prayer, charity and hope.',
      body: [
        ArticleParagraph(
          'Surah Al-Baqarah has 286 ayahs and was revealed in Madinah, as the '
          'first Muslim community was being formed. It covers belief, '
          'worship, family law, trade and the stories of earlier nations. The '
          'Prophet ﷺ encouraged its recitation in the home.',
        ),
        ArticleEvidence(
          'Do not make your houses graves. Shaytan flees from the house in '
              'which Surah Al-Baqarah is recited.',
          'Sahih Muslim 780',
          isQuran: false,
        ),
        ArticleHeading('1. The Quran is guidance for the mindful'),
        ArticleEvidence(
          'This is the Book about which there is no doubt, a guidance for '
              'those conscious of Allah.',
          'Al-Baqarah 2:2',
        ),
        ArticleParagraph(
          'Guidance is offered to everyone, but it benefits those who come to '
          'it with taqwa, a heart that wants to obey.',
        ),
        ArticleHeading('2. Seek help through patience and prayer'),
        ArticleEvidence(
          'O you who believe, seek help through patience and prayer. Indeed, '
              'Allah is with the patient.',
          'Al-Baqarah 2:153',
        ),
        ArticleHeading('3. Tests are part of life'),
        ArticleParagraph(
          'Ayahs 155–157 say that people will be tested with fear, hunger and '
          'loss of wealth, lives and crops, and give glad tidings to those who '
          'say, "Indeed we belong to Allah and to Him we will return."',
        ),
        ArticleHeading('4. Allah is near'),
        ArticleEvidence(
          'When My servants ask you about Me, I am near. I respond to the call '
              'of the caller when he calls upon Me.',
          'Al-Baqarah 2:186',
        ),
        ArticleHeading('5. Fasting builds taqwa'),
        ArticleParagraph(
          'Ayah 183 prescribes the fast of Ramadan "as it was prescribed for '
          'those before you, so that you may become mindful of Allah". The '
          'goal of fasting is the change it makes in the heart.',
        ),
        ArticleHeading('6. Charity multiplies'),
        ArticleParagraph(
          'Ayah 261 compares wealth spent for Allah to a single grain that '
          'grows seven ears, with a hundred grains in each ear, and Allah '
          'multiplies further for whom He wills. Ayah 264 warns that reminding '
          'people of favours, or hurting them, cancels the reward.',
        ),
        ArticleHeading('7. No soul is burdened beyond its capacity'),
        ArticleEvidence(
          'Allah does not burden a soul beyond that it can bear.',
          'Al-Baqarah 2:286',
        ),
        ArticleParagraph(
          'The surah closes with a supplication for forgiveness and help. The '
          'Prophet ﷺ said that whoever recites the last two ayahs of Surah '
          'Al-Baqarah at night, they will suffice him (Sahih al-Bukhari 5009; '
          'Sahih Muslim 807).',
        ),
      ],
    ),

    // ── Seerah ───────────────────────────────────────────────────────────────
    IslamicArticle(
      slug: 'early-life-of-prophet-muhammad',
      title: 'The Early Life of Prophet Muhammad ﷺ',
      category: 'Seerah',
      featured: true,
      image: '${_img}arabic_Entrance.png',
      excerpt:
          'Orphaned young, raised by his grandfather and uncle, and known in '
          'Makkah as al-Amin, the trustworthy: the years before revelation.',
      body: [
        ArticleParagraph(
          'Muhammad ibn Abdullah ﷺ was born in Makkah into the clan of Banu '
          'Hashim of the tribe of Quraysh, in the year known as the Year of '
          'the Elephant, around 570 CE. His father Abdullah died before he '
          'was born.',
        ),
        ArticleHeading('Childhood'),
        ArticleParagraph(
          'Following the custom of Makkah, he was nursed in the desert by '
          'Halimah as-Sa\'diyyah of the Banu Sa\'d. When he was about six his '
          'mother Aminah died at al-Abwa, on the way back from Madinah. His '
          'grandfather Abd al-Muttalib cared for him until he died two years '
          'later, and then his uncle Abu Talib took him into his home.',
        ),
        ArticleEvidence(
          'Did He not find you an orphan and give you refuge? And He found you '
              'lost and guided you, and found you poor and made you self-'
              'sufficient.',
          'Surah Ad-Duha 93:6–8',
        ),
        ArticleHeading('Youth and work'),
        ArticleParagraph(
          'As a young man he tended sheep for the people of Makkah, and later '
          'travelled with trade caravans to Syria. His honesty in trade was so '
          'well known that he was called al-Amin, the trustworthy, and '
          'as-Sadiq, the truthful.',
        ),
        ArticleParagraph(
          'Khadijah bint Khuwaylid, a respected merchant, entrusted him with '
          'her trade. Impressed by his character, she proposed marriage, and '
          'they married when he was twenty-five. She was his support for the '
          'rest of her life and the first person to believe in his message.',
        ),
        ArticleHeading('The Black Stone'),
        ArticleParagraph(
          'When he was about thirty-five, Quraysh rebuilt the Kaaba and '
          'nearly came to blows over which clan would have the honour of '
          'setting the Black Stone in place. They agreed to accept the '
          'judgement of the next man to enter, and it was Muhammad ﷺ. He '
          'placed the stone on a cloth, had a leader of each clan lift a '
          'corner, and set it in place himself.',
        ),
        ArticleHeading('The cave of Hira'),
        ArticleParagraph(
          'In the years before prophethood he spent time in seclusion in the '
          'cave of Hira near Makkah. There, at the age of forty, the angel '
          'Jibril came to him with the first revelation: "Read in the name of '
          'your Lord who created" (Surah Al-Alaq 96:1).',
        ),
        ArticleHeading('Lessons for today'),
        ArticleList([
          'Hardship in childhood did not prevent greatness; Allah cared for '
              'him at every stage.',
          'Honest work and trustworthiness earned him respect long before '
              'prophethood.',
          'Wisdom and fairness can settle disputes without conflict.',
        ]),
      ],
    ),

    // ── Akhlaq ───────────────────────────────────────────────────────────────
    IslamicArticle(
      slug: 'sincerity-ikhlas-in-worship',
      title: 'The Importance of Sincerity (Ikhlas) in Worship',
      category: 'Akhlaq',
      image: '${_img}flower.png',
      excerpt:
          'Deeds are judged by their intentions. What sincerity means, why it '
          'matters, and how to protect it.',
      body: [
        ArticleParagraph(
          'Ikhlas means doing a deed for the sake of Allah alone, not for '
          'praise, status or any worldly return. It is the condition that '
          'turns an ordinary action into worship.',
        ),
        ArticleEvidence(
          'Actions are only by intentions, and every person will have only '
              'what he intended.',
          'Sahih al-Bukhari 1; Sahih Muslim 1907',
          isQuran: false,
        ),
        ArticleEvidence(
          'They were not commanded except to worship Allah, being sincere to '
              'Him in religion.',
          'Surah Al-Bayyinah 98:5',
        ),
        ArticleHeading('Allah looks at the heart'),
        ArticleEvidence(
          'Allah does not look at your appearance or your wealth, but He '
              'looks at your hearts and your deeds.',
          'Sahih Muslim 2564',
          isQuran: false,
        ),
        ArticleHeading('The danger of showing off'),
        ArticleParagraph(
          'Riya, performing worship so that people see and praise it, is the '
          'opposite of sincerity. The Prophet ﷺ feared it for his followers '
          'and called it the "minor shirk" (Musnad Ahmad). Surah Al-Kahf ends '
          'with the reminder that whoever hopes to meet his Lord should do '
          'righteous work and associate no one in the worship of his Lord '
          '(18:110).',
        ),
        ArticleHeading('Protecting sincerity'),
        ArticleList([
          'Renew your intention before an act and remind yourself who it is '
              'for.',
          'Keep some good deeds hidden, such as voluntary prayer at night or '
              'charity no one knows about.',
          'Do not abandon a good deed for fear of showing off; correct the '
              'intention and continue.',
          'Ask Allah for sincerity: it is a gift He gives to those who seek '
              'it.',
        ]),
        ArticleParagraph(
          'Sincerity also brings peace. A person who works for Allah is not '
          'crushed by criticism or inflated by praise, because the only '
          'opinion that matters is His.',
        ),
      ],
    ),

    // ── Family & Society ────────────────────────────────────────────────────
    IslamicArticle(
      slug: 'building-a-blessed-muslim-family',
      title: 'Building a Blessed Muslim Family',
      category: 'Family & Society',
      image: '${_img}mosque.png',
      excerpt:
          'Tranquillity, affection and mercy: the Quranic picture of family '
          'life and the Prophet\'s ﷺ example at home.',
      body: [
        ArticleParagraph(
          'Islam treats the family as the first school and the foundation of '
          'society. A home built on faith, kindness and shared responsibility '
          'produces people who carry those qualities into the world.',
        ),
        ArticleEvidence(
          'Among His signs is that He created for you spouses from among '
              'yourselves so that you may find tranquillity in them, and He placed '
              'between you affection and mercy.',
          'Surah Ar-Rum 30:21',
        ),
        ArticleHeading('Everyone is a shepherd'),
        ArticleEvidence(
          'Each of you is a shepherd and each of you is responsible for his '
              'flock.',
          'Sahih al-Bukhari 893; Sahih Muslim 1829',
          isQuran: false,
        ),
        ArticleParagraph(
          'The hadith goes on to name the ruler, the man over his household '
          'and the woman over her husband\'s home and children. Family life '
          'is a trust, and each member has a role in caring for the others.',
        ),
        ArticleHeading('The Prophet ﷺ at home'),
        ArticleEvidence(
          'The best of you is the one who is best to his family, and I am the '
              'best of you to my family.',
          "Jami' at-Tirmidhi 3895",
          isQuran: false,
        ),
        ArticleParagraph(
          'Aishah was asked what he did at home. She said he served his '
          'family, and when the time for prayer came he went out to pray '
          '(Sahih al-Bukhari 676).',
        ),
        ArticleHeading('Honouring parents'),
        ArticleParagraph(
          'Allah joins kindness to parents with His own worship: "Your Lord '
          'has decreed that you worship none but Him, and that you be good to '
          'parents" (Al-Isra 17:23). Not even a word of irritation is to be '
          'said to them in their old age, and the believer prays, "My Lord, '
          'have mercy on them as they raised me when I was small" (17:24).',
        ),
        ArticleHeading('Practical steps'),
        ArticleList([
          'Pray together when you can, and read a little Quran as a family.',
          'Eat together and talk; the Prophet ﷺ made time for his family.',
          'Speak gently and settle disagreements calmly, without harshness.',
          'Teach children by example before instruction.',
          'Keep ties with relatives; Allah promised to keep ties with those '
              'who keep them.',
        ]),
        ArticleEvidence(
          'O you who believe, protect yourselves and your families from a '
              'Fire.',
          'Surah At-Tahrim 66:6',
        ),
      ],
    ),

    // ── Islamic History ─────────────────────────────────────────────────────
    IslamicArticle(
      slug: 'lessons-from-the-lives-of-the-prophets',
      title: 'Lessons from the Lives of the Prophets',
      category: 'Islamic History',
      image: '${_img}arabic_Entrance.png',
      excerpt:
          'Nuh\'s patience, Ibrahim\'s trust, Yusuf\'s forgiveness, Yunus\'s '
          'repentance: what the prophets\' stories teach us.',
      body: [
        ArticleEvidence(
          'In their stories there is certainly a lesson for people of '
              'understanding.',
          'Surah Yusuf 12:111',
        ),
        ArticleParagraph(
          'The Quran does not tell the prophets\' stories as history alone. '
          'Each one teaches a quality the believer needs.',
        ),
        ArticleHeading('Nuh: patience in calling to good'),
        ArticleParagraph(
          'Nuh called his people for nine hundred and fifty years (Al-'
          'Ankabut 29:14), by night and by day, in public and in private, and '
          'only a few believed. He never gave up the message.',
        ),
        ArticleHeading('Ibrahim: complete trust in Allah'),
        ArticleParagraph(
          'Ibrahim stood alone against the idols of his people, was thrown '
          'into the fire and was saved, and was ready to sacrifice his son '
          'when commanded (As-Saffat 37:102–107). His son Ismail answered, '
          '"Father, do as you are commanded; you will find me, if Allah '
          'wills, among the patient."',
        ),
        ArticleHeading('Musa: courage with humility'),
        ArticleParagraph(
          'Sent to Pharaoh, the most powerful ruler of his time, Musa asked '
          'Allah for strength and help.',
        ),
        ArticleEvidence(
          'My Lord, expand my chest for me, ease my task for me, and untie the '
              'knot from my tongue so they may understand my speech.',
          'Surah Ta-Ha 20:25–28',
        ),
        ArticleHeading('Yusuf: forgiveness after injustice'),
        ArticleParagraph(
          'Betrayed by his brothers, sold into slavery and imprisoned '
          'unjustly, Yusuf rose to authority in Egypt. When his brothers came '
          'to him in need he said, "No blame upon you today. May Allah forgive '
          'you" (Yusuf 12:92).',
        ),
        ArticleHeading('Ayyub and Yunus: turning to Allah in hardship'),
        ArticleParagraph(
          'Ayyub bore long illness and loss and called out, "Harm has touched '
          'me, and You are the Most Merciful of the merciful" (Al-Anbiya '
          '21:83). Yunus, in the darkness of the whale, called out, "There is '
          'no god but You, glory be to You; I was among the wrongdoers" '
          '(21:87), and Allah saved him. The Prophet ﷺ said no Muslim makes '
          'that supplication for anything without Allah answering him '
          "(Jami' at-Tirmidhi 3505).",
        ),
        ArticleHeading('The final Messenger ﷺ'),
        ArticleParagraph(
          'All of these qualities came together in Muhammad ﷺ, the Seal of '
          'the Prophets (Al-Ahzab 33:40), whom Allah describes as "an '
          'excellent example for whoever hopes in Allah and the Last Day" '
          '(33:21).',
        ),
      ],
    ),

    // ── Contemporary Issues ─────────────────────────────────────────────────
    IslamicArticle(
      slug: 'islam-in-the-modern-world',
      title: 'Islam in the Modern World',
      category: 'Contemporary Issues',
      image: '${_img}quran.png',
      excerpt:
          'Balance, knowledge and good conduct: timeless principles for '
          'living as a Muslim amid technology, information and change.',
      body: [
        ArticleParagraph(
          'Every generation faces new questions, but the principles a Muslim '
          'lives by do not change. The Quran describes this ummah as a '
          'balanced community.',
        ),
        ArticleEvidence(
          'Thus We have made you a middle nation, so that you may be witnesses '
              'over mankind.',
          'Surah Al-Baqarah 2:143',
        ),
        ArticleHeading('Ease, not extremism'),
        ArticleEvidence(
          'The religion is ease, and no one makes the religion hard except '
              'that it overcomes him. So be moderate, come close to perfection, '
              'and receive glad tidings.',
          'Sahih al-Bukhari 39',
          isQuran: false,
        ),
        ArticleHeading('Seeking knowledge'),
        ArticleParagraph(
          'The first word revealed was "Read" (Al-Alaq 96:1), and the Prophet '
          'ﷺ said that seeking knowledge is an obligation on every Muslim '
          '(Sunan Ibn Majah 224). Learning the religion properly, from '
          'reliable teachers and sources, protects against confusion and '
          'misinformation.',
        ),
        ArticleHeading('Verifying information'),
        ArticleEvidence(
          'O you who believe, if a wrongdoer brings you news, verify it, lest '
              'you harm a people out of ignorance.',
          'Surah Al-Hujurat 49:6',
        ),
        ArticleParagraph(
          'This ayah is a guide for the age of social media: check before '
          'sharing, and do not spread what you cannot confirm. The same surah '
          'forbids mockery, suspicion, spying and backbiting (49:11–12), all '
          'of which are easy to fall into online.',
        ),
        ArticleHeading('Living together'),
        ArticleEvidence(
          'O mankind, We created you from a male and a female and made you '
              'nations and tribes so that you may know one another. The most noble '
              'of you in the sight of Allah is the most righteous.',
          'Surah Al-Hujurat 49:13',
        ),
        ArticleHeading('Practical guidance'),
        ArticleList([
          'Use technology for benefit: Quran, learning and keeping family '
              'ties, and set limits on what wastes time.',
          'Guard the five daily prayers; they anchor a busy day.',
          'Be honest in work and trade; it is part of faith.',
          'Show the beauty of Islam through good character with everyone.',
        ]),
      ],
    ),

    // ── Fiqh ─────────────────────────────────────────────────────────────────
    IslamicArticle(
      slug: 'salah-the-pillar-of-the-religion',
      title: 'Salah: The Pillar of a Muslim\'s Day',
      category: 'Fiqh',
      image: '${_img}mosque.png',
      excerpt:
          'Why the five daily prayers hold such a central place, the '
          'conditions for a valid prayer, and how to pray with focus.',
      body: [
        ArticleParagraph(
          'After the declaration of faith, prayer is the most important act '
          'in Islam. It is the second of the five pillars and the believer\'s '
          'daily meeting with Allah.',
        ),
        ArticleEvidence(
          'Islam is built on five: testifying that there is no god but Allah '
              'and that Muhammad is the Messenger of Allah, establishing prayer, '
              'giving zakah, Hajj, and fasting Ramadan.',
          'Sahih al-Bukhari 8; Sahih Muslim 16',
          isQuran: false,
        ),
        ArticleEvidence(
          'Indeed, prayer has been decreed upon the believers at fixed times.',
          'Surah An-Nisa 4:103',
        ),
        ArticleHeading('What prayer does'),
        ArticleParagraph(
          'The Quran says prayer "prevents immorality and wrongdoing" (Al-'
          'Ankabut 29:45). The Prophet ﷺ compared the five prayers to a river '
          'at a person\'s door in which he bathes five times a day: no dirt '
          'would remain on him, and in the same way Allah wipes away sins '
          'through the prayers (Sahih al-Bukhari 528; Sahih Muslim 667).',
        ),
        ArticleHeading('Conditions of a valid prayer'),
        ArticleList([
          'Being Muslim, sane and of the age of discernment.',
          'Purity: wudu (or ghusl when required) and clean body, clothes and '
              'place.',
          'The time of the prayer having begun.',
          'Covering the awrah.',
          'Facing the qiblah, towards the Kaaba in Makkah.',
          'The intention in the heart for the specific prayer.',
        ]),
        ArticleHeading('Praying with khushu'),
        ArticleParagraph(
          'Khushu is humility and presence of heart in prayer. Allah praises '
          '"the believers who are humble in their prayers" (Al-Mu\'minun '
          '23:1–2). Practical ways to build it include preparing early, '
          'praying in a calm place, learning the meaning of what you recite, '
          'and taking your time in each position, as the Prophet ﷺ taught '
          'the man who prayed hastily (Sahih al-Bukhari 757).',
        ),
        ArticleHeading('The first deed judged'),
        ArticleParagraph(
          'The Prophet ﷺ said the first of a servant\'s deeds to be judged on '
          'the Day of Resurrection is the prayer: if it is sound, the rest of '
          "his deeds will be sound (Jami' at-Tirmidhi 413; Sunan an-Nasa'i "
          '465). Guarding it is guarding everything else.',
        ),
      ],
    ),

    // ── Akhlaq ───────────────────────────────────────────────────────────────
    IslamicArticle(
      slug: 'good-character-heaviest-on-the-scale',
      title: 'Good Character: The Heaviest Deed on the Scale',
      category: 'Akhlaq',
      image: '${_img}flower.png',
      excerpt:
          'The Prophet ﷺ was sent to perfect good character. What the Quran '
          'and Sunnah teach about how we treat people.',
      body: [
        ArticleEvidence(
          'And indeed, you are of a great moral character.',
          'Surah Al-Qalam 68:4',
        ),
        ArticleParagraph(
          'Allah praised His Messenger ﷺ above all for his character. '
          'Good character, husn al-khuluq, is not an extra in Islam; it is at '
          'the heart of the message.',
        ),
        ArticleEvidence(
          'Nothing is heavier on the scale of the believer on the Day of '
              'Resurrection than good character.',
          "Jami' at-Tirmidhi 2002; Sunan Abi Dawud 4799",
          isQuran: false,
        ),
        ArticleHeading('What good character looks like'),
        ArticleList([
          'Truthfulness in speech and keeping promises.',
          'Gentleness: the Prophet ﷺ said gentleness beautifies everything it '
              'is in (Sahih Muslim 2594).',
          'Humility: "The servants of the Most Merciful are those who walk '
              'upon the earth gently" (Al-Furqan 25:63).',
          'Controlling anger: the strong person is the one who controls '
              'himself when angry (Sahih al-Bukhari 6114).',
          'Smiling and kind words, which the Prophet ﷺ counted as charity.',
        ]),
        ArticleHeading('Responding to harm with good'),
        ArticleEvidence(
          'Good and evil are not equal. Repel evil with what is better, and '
              'the one between you and him there was enmity will become as '
              'though he were a devoted friend.',
          'Surah Fussilat 41:34',
        ),
        ArticleHeading('Character and faith'),
        ArticleParagraph(
          'The Prophet ﷺ said the believers most complete in faith are those '
          "best in character (Jami' at-Tirmidhi 1162). Prayer and fasting "
          'are meant to show in how we speak, deal and forgive. A person who '
          'prays but harms his neighbours has not yet understood his worship.',
        ),
        ArticleParagraph(
          'Character can be learned. Spend time with good people, read about '
          'the Prophet\'s ﷺ conduct, notice your faults honestly, and ask '
          'Allah, as he did: "O Allah, guide me to the best of character; '
          'none guides to the best of it but You" (Sahih Muslim 771).',
        ),
      ],
    ),

    // ── Islamic History ─────────────────────────────────────────────────────
    IslamicArticle(
      slug: 'the-hijrah-from-makkah-to-madinah',
      title: 'The Hijrah: From Makkah to Madinah',
      category: 'Islamic History',
      image: '${_img}arabic_Entrance.png',
      excerpt:
          'The migration of 622 CE that began the Islamic calendar: how it '
          'happened and what it built.',
      body: [
        ArticleParagraph(
          'For thirteen years after the first revelation, the Prophet ﷺ '
          'called the people of Makkah to Islam. The believers faced mockery, '
          'boycott and torture. When the people of Yathrib accepted Islam and '
          'pledged to protect him, Allah permitted the Muslims to migrate.',
        ),
        ArticleHeading('The journey'),
        ArticleParagraph(
          'In 622 CE the Prophet ﷺ left Makkah with Abu Bakr as-Siddiq. Ali '
          'ibn Abi Talib slept in his bed to delay those plotting against '
          'him. The two hid for three nights in the cave of Thawr while their '
          'pursuers searched the mountain.',
        ),
        ArticleEvidence(
          'When he said to his companion, "Do not grieve; indeed Allah is with '
              'us." Then Allah sent down His tranquillity upon him.',
          'Surah At-Tawbah 9:40',
        ),
        ArticleHeading('Arrival and a new community'),
        ArticleParagraph(
          'At Quba, on the edge of Madinah, he founded the first mosque. In '
          'Madinah itself he built the Prophet\'s Mosque, and the city that '
          'had been called Yathrib became Madinat an-Nabi, the City of the '
          'Prophet.',
        ),
        ArticleParagraph(
          'He joined the emigrants from Makkah (the Muhajirun) and the '
          'helpers of Madinah (the Ansar) in brotherhood, pairing them so '
          'that the Ansar shared their homes and wealth. The Quran praises '
          'the Ansar for preferring others over themselves even when in need '
          '(Al-Hashr 59:9).',
        ),
        ArticleParagraph(
          'He also set out a written covenant, often called the Constitution '
          'of Madinah, describing the rights and duties of the city\'s '
          'communities, including its Jewish tribes, and their duty to '
          'defend the city together.',
        ),
        ArticleHeading('The start of the calendar'),
        ArticleParagraph(
          'During the caliphate of Umar ibn al-Khattab, the companions chose '
          'the year of the Hijrah as the first year of the Islamic calendar. '
          'Every Hijri date is counted from it.',
        ),
        ArticleHeading('Lessons'),
        ArticleList([
          'Careful planning goes together with trust in Allah.',
          'Sacrifice for faith is answered with Allah\'s help.',
          'Brotherhood and generosity build strong communities.',
          'Hijrah also has an inner meaning: leaving what Allah has '
              'forbidden (Sahih al-Bukhari 10).',
        ]),
      ],
    ),
  ];
}
