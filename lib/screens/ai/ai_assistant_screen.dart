import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../services/locale_state.dart';
import '../../theme/app_theme.dart';
import '../../theme/widgets.dart';

class AiAssistantScreen extends StatefulWidget {
  final bool guestMode;

  const AiAssistantScreen({super.key, this.guestMode = false});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  String? _dailyTip;
  List<String> _suggestions = const [];
  List<AiConversationModel> _conversations = const [];
  int? _activeConversationId;
  List<AiMessageModel> _messages = const [];

  bool _loading = true;
  bool _sending = false;
  String? _error;

  bool get _isGuest =>
      widget.guestMode || !context.read<AuthState>().isAuthenticated;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = context.read<EBloodApi>();
    try {
      final tipFuture = api.getDailyTip().catchError((_) => '');
      final sugFuture =
          api.getSuggestedQuestions().catchError((_) => <String>[]);
      final results = await Future.wait([tipFuture, sugFuture]);
      _dailyTip = (results[0] as String).isEmpty ? null : results[0] as String;
      _suggestions = results[1] as List<String>;

      if (!_isGuest) {
        final convs = await api.getConversations();
        _conversations = convs;
        if (convs.isNotEmpty) {
          _activeConversationId = convs.first.conversationId;
          _messages = await api.getConversationMessages(_activeConversationId!);
        }
      }
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'Unable to load eBlood AI: $e';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _selectConversation(int conversationId) async {
    setState(() {
      _activeConversationId = conversationId;
      _loading = true;
      _error = null;
    });
    try {
      final msgs = await context
          .read<EBloodApi>()
          .getConversationMessages(conversationId);
      if (mounted) setState(() => _messages = msgs);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _newConversation() async {
    if (_isGuest) {
      setState(() => _messages = const []);
      return;
    }
    try {
      final conv = await context.read<EBloodApi>().createConversation();
      if (mounted) {
        setState(() {
          _conversations = [conv, ..._conversations];
          _activeConversationId = conv.conversationId;
          _messages = const [];
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _deleteConversation(int id) async {
    try {
      await context.read<EBloodApi>().deleteConversation(id);
      if (mounted) {
        setState(() {
          _conversations =
              _conversations.where((c) => c.conversationId != id).toList();
          if (_activeConversationId == id) {
            _activeConversationId = _conversations.isNotEmpty
                ? _conversations.first.conversationId
                : null;
            _messages = const [];
          }
        });
        if (_activeConversationId != null) {
          _selectConversation(_activeConversationId!);
        }
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _inputCtrl.text).trim();
    if (text.isEmpty || _sending) return;
    if (preset == null) _inputCtrl.clear();

    final locale = context.read<LocaleState>();
    final api = context.read<EBloodApi>();

    setState(() {
      _sending = true;
      _error = null;
      _messages = [
        ..._messages,
        AiMessageModel(sender: 'USER', content: text),
      ];
    });
    _scrollToBottom();

    try {
      final res = await api.sendAiChat(
        message: text,
        conversationId: _isGuest ? null : _activeConversationId,
        language: locale.isNepali ? 'ne' : 'en',
        authenticated: !_isGuest,
      );
      final data = res['data'] as Map<String, dynamic>? ?? res;
      final replyText = (data['answer'] ??
              data['reply'] ??
              (data['aiMessage'] is Map
                  ? (data['aiMessage'] as Map)['messageContent']
                  : null) ??
              res['message'] ??
              'Response received.')
          .toString();

      final newConvId = int.tryParse('${data['conversationId'] ?? ''}');
      if (newConvId != null && !_isGuest) {
        _activeConversationId = newConvId;
      }

      if (mounted) {
        setState(() {
          _messages = [
            ..._messages,
            AiMessageModel(
              sender: 'AI',
              content: replyText,
              modelName: data['model']?.toString(),
            ),
          ];
        });
        _scrollToBottom();
        if (!_isGuest) {
          api.getConversations().then((list) {
            if (mounted) setState(() => _conversations = list);
          }).catchError((_) {});
        }
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _messages = [
            ..._messages,
            AiMessageModel(
              sender: 'AI',
              content: 'Error: ${e.message}',
              status: 'FAILED',
            ),
          ];
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isGuest ? 'eBlood AI (Guest)' : 'eBlood AI Assistant'),
        actions: [
          IconButton(
            tooltip: 'New Chat',
            onPressed: _newConversation,
            icon: const Icon(Icons.add_comment_outlined),
          ),
          if (!_isGuest && _conversations.isNotEmpty)
            PopupMenuButton<int>(
              icon: const Icon(Icons.history_rounded),
              onSelected: _selectConversation,
              itemBuilder: (ctx) => _conversations
                  .map(
                    (c) => PopupMenuItem<int>(
                      value: c.conversationId,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              c.title,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: () {
                              Navigator.of(ctx).pop();
                              _deleteConversation(c.conversationId);
                            },
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
      body: Column(
        children: [
          if (_dailyTip != null)
            Container(
              width: double.infinity,
              color: AppTheme.crimsonLight,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.lightbulb_outline_rounded,
                    color: AppTheme.crimson,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tip: $_dailyTip',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.ink,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: AppErrorBanner(message: _error!),
            ),
          Expanded(
            child: _loading
                ? const AppLoadingView(message: 'Connecting to eBlood AI...')
                : _messages.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          const SizedBox(height: 16),
                          const Icon(
                            Icons.smart_toy_rounded,
                            size: 54,
                            color: AppTheme.crimson,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Ask about donor eligibility, blood compatibility, post-donation care, or finding blood in Nepal.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppTheme.muted),
                          ),
                          if (_suggestions.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            const SectionHeader(title: 'Suggested Questions'),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _suggestions
                                  .map(
                                    (q) => ActionChip(
                                      label: Text(q),
                                      onPressed: () => _send(q),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ],
                      )
                    : ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.all(14),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          final isUser = msg.isUser;
                          return Align(
                            alignment: isUser
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              constraints: const BoxConstraints(maxWidth: 320),
                              decoration: BoxDecoration(
                                color: isUser
                                    ? AppTheme.crimson
                                    : msg.isFailed
                                        ? AppTheme.danger.withAlpha(20)
                                        : Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: isUser
                                    ? null
                                    : Border.all(color: AppTheme.border),
                              ),
                              child: Text(
                                msg.content,
                                style: TextStyle(
                                  color: isUser ? Colors.white : AppTheme.ink,
                                  fontSize: 14,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppTheme.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Ask eBlood AI...',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: AppTheme.crimson,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _sending ? null : () => _send(),
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
