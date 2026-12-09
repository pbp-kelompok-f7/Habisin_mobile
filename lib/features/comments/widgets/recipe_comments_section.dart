import 'package:material_ui/material_ui.dart';
import 'package:habisin_mobile/features/auth/screens/login_screen.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/comments/comment.dart';
import 'package:habisin_mobile/features/comments/comments_api.dart';
import 'package:http/http.dart' as http;

const _likeOrange = Color(0xFFF0531C);
const _inputBg = Color(0xFFF7EDDA);
const _inputBorder = Color(0xFFECDCC0);
const _disabledSendBg = Color(0xFFE8DCC3);
const _disabledSendFg = Color(0xFF7C7462);
const _avatarPalette = <(Color, Color)>[
  (Color(0xFFF7DFBA), Color(0xFF5B3D12)),
  (Color(0xFFFFA74F), Color(0xFF3B1F00)),
  (Color(0xFF09332C), Color(0xFFF7EDDA)),
  (Color(0xFF2E4B3C), Color(0xFFF7EDDA)),
  (Color(0xFFE8D5F0), Color(0xFF4A2A5C)),
  (Color(0xFFCFE3F5), Color(0xFF16405F)),
];

class RecipeCommentsSection extends StatefulWidget {
  const RecipeCommentsSection({
    super.key,
    required this.recipeId,
    this.baseUrl,
    this.client,
  });

  final int recipeId;
  final String? baseUrl;
  final http.Client? client;

  @override
  State<RecipeCommentsSection> createState() => _RecipeCommentsSectionState();
}

class _RecipeCommentsSectionState extends State<RecipeCommentsSection> {
  static const int _initialCommentCount = 5;

  final TextEditingController _controller = TextEditingController();
  List<RecipeComment> _comments = const [];
  bool _loading = true;
  bool _submitting = false;
  bool _showAll = false;
  String? _loadError;
  String? _actionError;

  @override
  void initState() {
    super.initState();
    AuthService.instance.addListener(_onAuthChanged);
    _loadComments();
  }

  @override
  void didUpdateWidget(covariant RecipeCommentsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.recipeId != widget.recipeId ||
        oldWidget.baseUrl != widget.baseUrl) {
      _showAll = false;
      _actionError = null;
      _loadComments();
    }
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_onAuthChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    _loadComments();
  }

  Future<void> _loadComments() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final fetched = await fetchRecipeComments(
        widget.baseUrl,
        widget.recipeId,
        token: AuthService.instance.token,
        client: widget.client,
      );
      if (!mounted) return;
      setState(() {
        _comments = fetched;
      });
    } on Exception {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load comments right now.';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openSignIn() async {
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(returnOnSuccess: true),
      ),
    );
    if (mounted) {
      await _loadComments();
    }
  }

  Future<void> _submitComment() async {
    final token = AuthService.instance.token;
    if (token == null) {
      await _openSignIn();
      return;
    }

    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _actionError = 'Comment cannot be empty.');
      return;
    }
    if (text.length > 1000) {
      setState(() => _actionError = 'Comment cannot exceed 1000 characters.');
      return;
    }

    setState(() {
      _submitting = true;
      _actionError = null;
    });

    try {
      final created = await postRecipeComment(
        widget.baseUrl,
        widget.recipeId,
        text,
        token: token,
        client: widget.client,
      );
      if (!mounted) return;
      setState(() {
        final next = List<RecipeComment>.from(_comments);
        final existingIdx = next.indexWhere((c) => c.id == created.id);
        if (existingIdx >= 0) {
          next[existingIdx] = created;
        } else {
          next.insert(0, created);
        }
        _comments = next;
        _controller.clear();
      });
      FocusScope.of(context).unfocus();
    } on http.ClientException catch (error) {
      if (!mounted) return;
      setState(() => _actionError = error.message);
    } on Exception {
      if (!mounted) return;
      setState(() => _actionError = 'Failed to send comment. Try again.');
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _toggleLike(RecipeComment comment) async {
    final token = AuthService.instance.token;
    if (token == null) {
      await _openSignIn();
      return;
    }

    setState(() => _actionError = null);
    try {
      final updated = await toggleCommentLike(
        widget.baseUrl,
        comment.id,
        token: token,
        client: widget.client,
      );
      if (!mounted) return;
      setState(() {
        _comments = [
          for (final item in _comments)
            if (item.id == updated.id) updated else item,
        ];
      });
    } on Exception {
      if (!mounted) return;
      setState(() => _actionError = 'Failed to update like. Try again.');
    }
  }

  Future<void> _deleteComment(RecipeComment comment) async {
    final token = AuthService.instance.token;
    if (token == null) return;

    setState(() => _actionError = null);
    try {
      await deleteRecipeComment(
        widget.baseUrl,
        comment.id,
        token: token,
        client: widget.client,
      );
      if (!mounted) return;
      setState(() {
        _comments = _comments.where((c) => c.id != comment.id).toList();
      });
    } on Exception {
      if (!mounted) return;
      setState(() => _actionError = 'Failed to delete comment. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final loggedIn = AuthService.instance.isLoggedIn;
    final shownComments = _showAll
        ? _comments
        : _comments.take(_initialCommentCount).toList();
    final hasMore = _comments.length > shownComments.length;
    final hasDraft = _controller.text.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Section header: Comments + count pill
        Row(
          children: [
            Semantics(
              header: true,
              child: Text(
                'Comments',
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              key: const Key('recipe-comment-count'),
              constraints: const BoxConstraints(minWidth: 26),
              height: 24,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.secondary,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${_comments.length}',
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        if (_actionError != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: colors.errorContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _actionError!,
              style: TextStyle(
                color: colors.onErrorContainer,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        // Compose card (or guest sign-in prompt)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: loggedIn
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _CurrentUserAvatar(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Write a comment',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            key: const Key('recipe-comment-input'),
                            controller: _controller,
                            enabled: !_submitting,
                            minLines: 3,
                            maxLines: 5,
                            maxLength: 1000,
                            onChanged: (_) => setState(() {}),
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 15,
                              height: 1.45,
                            ),
                            decoration: InputDecoration(
                              hintText:
                                  'Share your tips or ingredient variations...',
                              hintStyle: const TextStyle(
                                color: Color(0xFF8A8A7F),
                              ),
                              counterText: '',
                              filled: true,
                              fillColor: _inputBg,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: _inputBorder,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: colors.primary,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton(
                              key: const Key('recipe-comment-send'),
                              style: FilledButton.styleFrom(
                                backgroundColor: hasDraft
                                    ? colors.onSurface
                                    : _disabledSendBg,
                                foregroundColor: hasDraft
                                    ? _inputBg
                                    : _disabledSendFg,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                  vertical: 11,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: _submitting ? null : _submitComment,
                              child: _submitting
                                  ? const SizedBox.square(
                                      dimension: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text(
                                      'Send',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        children: [
                          GestureDetector(
                            onTap: _openSignIn,
                            child: Text(
                              'Sign in',
                              style: TextStyle(
                                color: colors.onSurface,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                          Text(
                            'to write a comment and like other comments.',
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 14),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: LinearProgressIndicator(
              semanticsLabel: 'Loading recipe comments',
            ),
          )
        else if (_loadError != null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _loadError!,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ),
                TextButton(
                  onPressed: _loadComments,
                  child: const Text('Try again'),
                ),
              ],
            ),
          )
        else if (shownComments.isEmpty)
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Text(
              'No comments yet. Be the first to share tips for this recipe!',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 14),
            ),
          )
        else
          for (final comment in shownComments)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _RecipeCommentCard(
                comment: comment,
                onLike: () => _toggleLike(comment),
                onDelete: () => _deleteComment(comment),
              ),
            ),
        if (hasMore)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Center(
              child: OutlinedButton(
                key: const Key('recipe-comments-view-more'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: colors.onSurface,
                  side: BorderSide(color: colors.outlineVariant),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => setState(() => _showAll = true),
                child: const Text(
                  'View more comments',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _RecipeCommentCard extends StatelessWidget {
  const _RecipeCommentCard({
    required this.comment,
    required this.onLike,
    required this.onDelete,
  });

  final RecipeComment comment;
  final VoidCallback onLike;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final likeColor = comment.isLiked ? _likeOrange : colors.onSurface;
    final (bg, fg) =
        _avatarPalette[comment.user.id.abs() % _avatarPalette.length];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Text(
                comment.user.initials,
                style: TextStyle(
                  color: fg,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      comment.user.displayName,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                    Text(
                      comment.timeAgo,
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  comment.content,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Semantics(
                      button: true,
                      toggled: comment.isLiked,
                      label: 'Like this comment',
                      child: InkWell(
                        key: Key('recipe-like-comment-${comment.id}'),
                        borderRadius: BorderRadius.circular(8),
                        onTap: onLike,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                comment.isLiked
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                size: 18,
                                color: likeColor,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${comment.likeCount}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: likeColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (comment.canDelete) ...[
                      const SizedBox(width: 16),
                      InkWell(
                        key: Key('recipe-delete-comment-${comment.id}'),
                        borderRadius: BorderRadius.circular(8),
                        onTap: onDelete,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          child: Text(
                            'Delete',
                            style: TextStyle(
                              fontSize: 13,
                              color: colors.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrentUserAvatar extends StatelessWidget {
  const _CurrentUserAvatar();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final auth = AuthService.instance;
    final displayName =
        auth.name ?? auth.profile?['username'] as String? ?? 'User';
    final initials = CommentUser.computeInitials(displayName);
    final localBytes = auth.localPhotoBytes;
    final photoUrl = auth.photoUrl;

    Widget fallback() => Center(
      child: Text(
        initials,
        style: TextStyle(
          color: colors.onSurface,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    Widget content = fallback();
    if (localBytes != null) {
      content = Image.memory(localBytes, fit: BoxFit.cover);
    } else if (photoUrl != null && photoUrl.isNotEmpty) {
      content = Image.network(
        photoUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback(),
      );
    }

    return ExcludeSemantics(
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFFB6E3F4),
          shape: BoxShape.circle,
          border: Border.all(color: colors.onSurface, width: 2),
        ),
        child: ClipOval(child: content),
      ),
    );
  }
}
