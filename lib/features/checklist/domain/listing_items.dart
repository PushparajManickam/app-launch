import 'dart:convert';

import 'package:characters/characters.dart';

import '../../../core/store_limits.dart';
import '../../project/domain/project.dart';

class ListingItem {
  const ListingItem(this.id, this.title, this.help, {this.problem, this.ready});

  /// Saved with the project, so never rename one.
  final String id;
  final String title;
  final String help;

  /// What to fix before this can be ticked, or null.
  final String? problem;

  /// The setup answer that says the user has this already.
  final Ready? ready;

  /// A tick stops counting if the text later breaks a limit.
  bool isDone(Project project) => problem == null && project.done.contains(id);
}

int characterCount(String text) => text.characters.length;

int byteCount(String text) => utf8.encode(text).length;

/// Null while [count] is within [limit].
String? tooLong(int count, int limit, String unit) => count <= limit
    ? null
    : '${count - limit} $unit${count - limit == 1 ? '' : 's'} too long.';

String? _problem(String name, String text, String? tooLong) =>
    text.trim().isEmpty
    ? 'Fill in the $name above first.'
    : tooLong == null
    ? null
    : 'The $name is $tooLong';

List<ListingItem> listingItems(Store store, Project project) => switch (store) {
  Store.googlePlay => [
    ListingItem(
      'play.name',
      'App name and short description',
      'Both are within the character limits.',
      problem: _problem(
        'short description',
        project.shortDescription,
        tooLong(
          characterCount(project.shortDescription),
          PlayLimits.shortDescription.value,
          'character',
        ),
      ),
      ready: Ready.listingText,
    ),
    const ListingItem(
      'play.description',
      'Full description',
      'Say what the app does in the first two lines.',
      ready: Ready.listingText,
    ),
    const ListingItem(
      'play.category',
      'Category and contact email',
      'The email is shown on your listing.',
    ),
    const ListingItem(
      'play.rating',
      'Content rating',
      'Answer the questionnaire to get a rating.',
    ),
    const ListingItem(
      'play.audience',
      'Target audience',
      'Extra rules apply if children can use the app.',
    ),
    const ListingItem(
      'play.dataSafety',
      'Data safety form',
      'Say what data the app collects, shares and protects.',
    ),
    const ListingItem(
      'play.privacy',
      'Privacy policy link',
      'A public page that opens without signing in.',
      ready: Ready.privacyPolicy,
    ),
  ],
  Store.appStore => [
    ListingItem(
      'ios.name',
      'App name and subtitle',
      'Both are within ${AppStoreLimits.subtitle.value} characters.',
      problem: _problem(
        'subtitle',
        project.subtitle,
        tooLong(
          characterCount(project.subtitle),
          AppStoreLimits.subtitle.value,
          'character',
        ),
      ),
      ready: Ready.listingText,
    ),
    ListingItem(
      'ios.description',
      'Description and keywords',
      'Keywords share a limit of ${AppStoreLimits.keywordBytes.value} bytes.',
      problem: _problem(
        'keywords field',
        project.keywords,
        tooLong(
          byteCount(project.keywords),
          AppStoreLimits.keywordBytes.value,
          'byte',
        ),
      ),
      ready: Ready.listingText,
    ),
    const ListingItem(
      'ios.support',
      'Support link',
      'A page where people can reach you.',
    ),
    const ListingItem(
      'ios.privacy',
      'Privacy policy link',
      'Every app on the App Store needs one.',
      ready: Ready.privacyPolicy,
    ),
    const ListingItem(
      'ios.privacyAnswers',
      'App privacy answers',
      'List the data each feature collects.',
    ),
    const ListingItem(
      'ios.age',
      'Age rating',
      'Answer the questionnaire in App Store Connect.',
    ),
    const ListingItem(
      'ios.export',
      'Export compliance',
      'Say whether the app uses non-standard encryption.',
    ),
    const ListingItem(
      'ios.notes',
      'Notes for the reviewer',
      'Include a demo login if the app needs an account.',
    ),
  ],
};
