import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/l10n/app_localizations.dart';

class FaqItem {
  const FaqItem(this.question, this.bullets);
  final String question;
  final List<String> bullets;
}

class FaqTopic {
  const FaqTopic(this.id, this.icon, this.title, this.items);
  final String id;
  final IconData icon;
  final String title;
  final List<FaqItem> items;
}

/// Localised FAQ topics (copy lives in the ARB files; answers use one line per bullet).
List<FaqTopic> faqTopics(AppLocalizations l) {
  FaqItem i(String q, String a) =>
      FaqItem(q, a.split('\n').where((s) => s.trim().isNotEmpty).toList());
  return [
    FaqTopic('rides', LucideIcons.car, l.faqTopicRides, [
      i(l.faqRides1Q, l.faqRides1A),
      i(l.faqRides2Q, l.faqRides2A),
      i(l.faqRides3Q, l.faqRides3A),
    ]),
    FaqTopic('account', LucideIcons.smartphone, l.faqTopicAccount, [
      i(l.faqAccount1Q, l.faqAccount1A),
      i(l.faqAccount2Q, l.faqAccount2A),
      i(l.faqAccount3Q, l.faqAccount3A),
    ]),
    FaqTopic('referrals', LucideIcons.gift, l.faqTopicReferrals, [
      i(l.faqReferrals1Q, l.faqReferrals1A),
      i(l.faqReferrals2Q, l.faqReferrals2A),
      i(l.faqReferrals3Q, l.faqReferrals3A),
    ]),
    FaqTopic('safety', LucideIcons.shieldAlert, l.faqTopicSafety, [
      i(l.faqSafety1Q, l.faqSafety1A),
      i(l.faqSafety2Q, l.faqSafety2A),
      i(l.faqSafety3Q, l.faqSafety3A),
    ]),
  ];
}
