import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/bookmarks/models/bookmarks_store.dart';
import 'package:habisin_mobile/features/comments/comment.dart';
import 'package:habisin_mobile/features/comments/comments_api.dart';
import 'package:habisin_mobile/features/comments/comments_screen.dart';
import 'package:habisin_mobile/features/discovery/models/discovery.dart';
import 'package:habisin_mobile/features/discovery/services/discovery_api.dart';
import 'package:habisin_mobile/features/recipe_detail/screens/recipe_detail_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('comments use the Django origin and the current token', () async {
    final client = MockClient((request) async {
      expect(
        request.url.toString(),
        'http://localhost:8010/api/comments/recipes/42/',
      );
      expect(request.headers['Authorization'], 'Token test-token');
      return http.Response('{"comments":[]}', 200);
    });

    final comments = await fetchRecipeComments(
      'http://localhost:8010/',
      42,
      token: 'test-token',
      client: client,
    );
    expect(comments, isEmpty);
  });

  test(
    'parses flat CommentSerializer payload returned by live Django API',
    () async {
      final client = MockClient((request) async {
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'count': 1,
              'comments': [
                {
                  'id': 2,
                  'recipe_id': 52940,
                  'username': 'amelindafedora09',
                  'content': 'halo',
                  'like_count': 0,
                  'is_liked': false,
                  'is_owner': true,
                  'created_at': '2026-11-01T13:58:03.813482Z',
                },
              ],
            }),
            200,
          );
        }
        expect(request.method, 'POST');
        return http.Response(
          jsonEncode({
            'id': 3,
            'recipe_id': 52940,
            'username': 'amelindafedora09',
            'content': 'test',
            'like_count': 0,
            'is_liked': false,
            'is_owner': true,
            'created_at': '2026-12-09T13:25:00Z',
          }),
          201,
        );
      });

      final fetched = await fetchRecipeComments(
        'https://habisin.test',
        52940,
        client: client,
      );
      expect(fetched, hasLength(1));
      expect(fetched.first.id, 2);
      expect(fetched.first.user.username, 'amelindafedora09');
      expect(fetched.first.user.displayName, 'amelindafedora09');
      expect(fetched.first.user.initials, 'AM');
      expect(fetched.first.canDelete, isTrue);

      final created = await postRecipeComment(
        'https://habisin.test',
        52940,
        'test',
        token: 'test-token',
        client: client,
      );
      expect(created.id, 3);
      expect(created.content, 'test');
      expect(created.user.username, 'amelindafedora09');
      expect(created.canDelete, isTrue);
    },
  );

  test('parses RecipeComment from Django DRF JSON payload', () {
    final comment = RecipeComment.fromJson({
      'id': 42,
      'recipe_id': 52772,
      'user': {
        'id': 7,
        'username': 'melinda',
        'display_name': 'Amelinda Fedora',
        'initials': 'AF',
      },
      'content': 'Replace seledri pakai daun bawang tetap enak!',
      'created_at': '2026-11-20T14:00:00Z',
      'time_ago': '5 mins ago',
      'like_count': 4,
      'is_liked': true,
      'can_delete': true,
    });

    expect(comment.id, 42);
    expect(comment.recipeId, 52772);
    expect(comment.user.displayName, 'Amelinda Fedora');
    expect(comment.user.initials, 'AF');
    expect(comment.likeCount, 4);
    expect(comment.isLiked, isTrue);
    expect(comment.canDelete, isTrue);
  });

  testWidgets(
    'Open Community Reviews, add comment, like, switch recipe, and delete',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(
        MaterialApp(home: CommentsScreen(store: CommentsStore())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Comments'), findsOneWidget);
      expect(find.text('Rachel'), findsOneWidget);

      // Submitting empty comment shows validation alert
      await tap(find.byKey(const Key('comment-send-button')));
      expect(find.text('Comment cannot be empty.'), findsOneWidget);

      // Write and send a comment
      await tester.enterText(
        find.byKey(const Key('comment-input')),
        'Bumbu bawang putihnya pas banget!',
      );
      await tester.pumpAndSettle();
      await tap(find.byKey(const Key('comment-send-button')));

      expect(find.text('Bumbu bawang putihnya pas banget!'), findsOneWidget);
      expect(find.text('Amelinda Fedora'), findsOneWidget);

      // Like an existing comment (id 101 has 3 likes initially)
      await tap(find.byKey(const Key('like-comment-101')));
      expect(find.text('4'), findsOneWidget);

      // Delete our newly added comment (id 1000)
      await tap(find.byKey(const Key('delete-comment-1000')));
      expect(find.text('Bumbu bawang putihnya pas banget!'), findsNothing);

      // Switch to empty recipe chip ("Spinach Cheese Omelet")
      await tap(find.text('Spinach Cheese Omelet'));
      expect(
        find.text(
          'No comments yet. Be the first to share tips for this recipe!',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'RecipeDetailScreen shows Comments section below Steps and supports add, like, delete',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      AuthService.instance.token = 'test-token';
      AuthService.instance.profile = {'name': 'linda', 'username': 'linda'};
      addTearDown(() {
        AuthService.instance.token = null;
        AuthService.instance.profile = null;
      });

      final comments = <Map<String, dynamic>>[
        {
          'id': 1,
          'recipe_id': 52772,
          'user': {
            'id': 1,
            'username': 'linda',
            'display_name': 'linda',
            'initials': 'LI',
          },
          'content': 'demn menarik',
          'created_at': '2026-11-01T10:00:00Z',
          'time_ago': '01/11/2026',
          'like_count': 1,
          'is_liked': true,
          'can_delete': true,
        },
      ];

      final mockClient = MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/discovery/recipes/52772/') {
          return http.Response(
            jsonEncode({
              'id': '52772',
              'name': 'Brown Stew Chicken',
              'image': 'https://img.test/52772.jpg',
              'ingredients': ['Chicken', 'Lime'],
              'ingredient_count': 2,
              'ingredient_measures': [
                {'name': 'Chicken', 'measure': '500 g'},
                {'name': 'Lime', 'measure': '1'},
              ],
              'instructions': ['Squeeze lime over chicken and rub well.'],
              'bookmarked': false,
              'in_saved_meals': false,
            }),
            200,
          );
        }
        if (path == '/api/comments/recipes/52772/' && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'recipe_id': 52772,
              'total': comments.length,
              'comments': comments,
            }),
            200,
          );
        }
        if (path == '/api/comments/recipes/52772/' &&
            request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final created = {
            'id': 2,
            'recipe_id': 52772,
            'user': {
              'id': 1,
              'username': 'linda',
              'display_name': 'linda',
              'initials': 'LI',
            },
            'content': body['content'],
            'created_at': '2026-12-09T12:00:00Z',
            'time_ago': 'Just now',
            'like_count': 0,
            'is_liked': false,
            'can_delete': true,
          };
          comments.insert(0, created);
          return http.Response(
            jsonEncode({'created': true, 'comment': created}),
            201,
          );
        }
        if (path == '/api/comments/2/like/' && request.method == 'POST') {
          final target = comments.firstWhere((c) => c['id'] == 2);
          target['is_liked'] = !(target['is_liked'] as bool);
          target['like_count'] = (target['is_liked'] as bool) ? 1 : 0;
          return http.Response(jsonEncode({'comment': target}), 200);
        }
        if (path == '/api/comments/2/' && request.method == 'DELETE') {
          comments.removeWhere((c) => c['id'] == 2);
          return http.Response(jsonEncode({'deleted': 2}), 200);
        }
        return http.Response('{}', 404);
      });

      final api = DiscoveryApi(
        client: mockClient,
        baseUrl: 'https://habisin.test',
      );
      const recipe = DiscoveryRecipe(
        id: '52772',
        name: 'Brown Stew Chicken',
        image: 'https://img.test/52772.jpg',
        ingredients: ['Chicken', 'Lime'],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: RecipeDetailScreen(
            recipe: recipe,
            api: api,
            bookmarks: BookmarksStore.sample(),
            commentsClient: mockClient,
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> scrollTo(Finder target) async {
        await tester.scrollUntilVisible(
          target,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
      }

      await scrollTo(find.text('Comments'));
      expect(find.text('demn menarik'), findsOneWidget);
      expect(find.text('Write a comment'), findsOneWidget);

      await scrollTo(find.byKey(const Key('recipe-comment-input')));
      await tester.enterText(
        find.byKey(const Key('recipe-comment-input')),
        'Enak banget pakai jeruk nipis!',
      );
      await tester.pumpAndSettle();

      await scrollTo(find.byKey(const Key('recipe-comment-send')));
      await tester.tap(find.byKey(const Key('recipe-comment-send')));
      await tester.pumpAndSettle();

      expect(find.text('Enak banget pakai jeruk nipis!'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('recipe-comment-count')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );

      final likeBtn = find.byKey(const Key('recipe-like-comment-2'));
      await scrollTo(likeBtn);
      await tester.tap(likeBtn);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: likeBtn, matching: find.text('1')),
        findsOneWidget,
      );

      final deleteBtn = find.byKey(const Key('recipe-delete-comment-2'));
      await scrollTo(deleteBtn);
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();
      expect(find.text('Enak banget pakai jeruk nipis!'), findsNothing);
    },
  );

  testWidgets(
    'Guest sees comments publicly and a Sign in prompt on RecipeDetailScreen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      AuthService.instance.token = null;

      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/discovery/recipes/52772/') {
          return http.Response(
            jsonEncode({
              'id': '52772',
              'name': 'Brown Stew Chicken',
              'image': 'https://img.test/52772.jpg',
              'ingredients': ['Chicken'],
              'ingredient_count': 1,
              'ingredient_measures': [
                {'name': 'Chicken', 'measure': '500 g'},
              ],
              'instructions': ['Cook it.'],
              'bookmarked': false,
              'in_saved_meals': false,
            }),
            200,
          );
        }
        if (request.url.path == '/api/comments/recipes/52772/') {
          return http.Response(
            jsonEncode({
              'recipe_id': 52772,
              'total': 1,
              'comments': [
                {
                  'id': 1,
                  'recipe_id': 52772,
                  'user': {
                    'id': 1,
                    'username': 'linda',
                    'display_name': 'linda',
                    'initials': 'LI',
                  },
                  'content': 'demn menarik',
                  'created_at': '2026-11-01T10:00:00Z',
                  'time_ago': '01/11/2026',
                  'like_count': 1,
                  'is_liked': false,
                  'can_delete': false,
                },
              ],
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: RecipeDetailScreen(
            recipe: const DiscoveryRecipe(
              id: '52772',
              name: 'Brown Stew Chicken',
              image: 'https://img.test/52772.jpg',
              ingredients: ['Chicken'],
            ),
            api: DiscoveryApi(
              client: mockClient,
              baseUrl: 'https://habisin.test',
            ),
            bookmarks: BookmarksStore.sample(),
            commentsClient: mockClient,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('demn menarik'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Write a comment'), findsNothing);
      expect(find.text('demn menarik'), findsOneWidget);
    },
  );
}
