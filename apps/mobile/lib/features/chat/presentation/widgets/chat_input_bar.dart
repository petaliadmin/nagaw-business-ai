import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/services/voice_service.dart';
import 'waveform_indicator.dart';

class ChatInputBar extends StatefulWidget {
  final void Function(String) onSend;
  final bool enabled;

  const ChatInputBar({super.key, required this.onSend, this.enabled = true});

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final _controller = TextEditingController();
  final _voice = VoiceService.instance;

  bool _hasText = false;
  bool _listening = false;
  bool _cancelling = false;
  String _baseTextBeforeListen = '';
  String _liveTranscript = '';
  Offset _pressStart = Offset.zero;

  // If finger drags more than this distance to the left, we treat it as cancel.
  static const double _cancelThresholdPx = 80;

  @override
  void dispose() {
    _voice.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty || !widget.enabled) return;
    widget.onSend(text);
    _controller.clear();
    setState(() => _hasText = false);
  }

  void _applyTranscript(String text, {bool commit = false}) {
    final prefix = _baseTextBeforeListen.isEmpty
        ? ''
        : '${_baseTextBeforeListen.trimRight()} ';
    final merged = '$prefix$text';
    _controller.value = TextEditingValue(
      text: merged,
      selection: TextSelection.collapsed(offset: merged.length),
    );
    if (mounted) {
      setState(() {
        _hasText = merged.trim().isNotEmpty;
        _liveTranscript = text;
      });
    }
  }

  Future<void> _startListening(Offset globalPosition) async {
    if (!widget.enabled || _listening) return;

    _pressStart = globalPosition;
    _baseTextBeforeListen = _controller.text;
    _liveTranscript = '';
    _cancelling = false;

    final ok = await _voice.start(
      onResult: (r) {
        if (!_cancelling) _applyTranscript(r.text);
      },
    );

    if (!ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Microphone indisponible')),
        );
      }
      return;
    }
    if (mounted) setState(() => _listening = true);
  }

  Future<void> _stopListening({required bool cancelled}) async {
    if (!_listening) return;
    _cancelling = cancelled;

    if (cancelled) {
      await _voice.cancel();
      if (mounted) {
        _controller.text = _baseTextBeforeListen;
        setState(() {
          _listening = false;
          _liveTranscript = '';
          _hasText = _baseTextBeforeListen.trim().isNotEmpty;
        });
      }
      return;
    }

    final fallbackResult = await _voice.stop();
    if (fallbackResult != null && fallbackResult.text.isNotEmpty) {
      _applyTranscript(fallbackResult.text, commit: true);
    }
    if (mounted) {
      setState(() {
        _listening = false;
        _liveTranscript = '';
      });
    }
  }

  void _onLongPressMove(LongPressMoveUpdateDetails d) {
    if (!_listening) return;
    final dx = d.globalPosition.dx - _pressStart.dx;
    final cancelling = dx < -_cancelThresholdPx;
    if (cancelling != _cancelling) {
      setState(() => _cancelling = cancelling);
    }
  }

  Widget _buildTrailingButton() {
    if (_hasText && !_listening && widget.enabled) {
      return GestureDetector(
        onTap: _send,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
          ),
          child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
        ),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (d) => _startListening(d.globalPosition),
      onLongPressMoveUpdate: _onLongPressMove,
      onLongPressEnd: (_) => _stopListening(cancelled: _cancelling),
      onLongPressCancel: () => _stopListening(cancelled: true),
      onTap: () {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              duration: Duration(seconds: 2),
              content: Text('Maintenez le bouton pour parler'),
            ),
          );
        }
      },
      child: AnimatedContainer(
        duration: AppSpacing.animFast,
        width: _listening ? 56 : 44,
        height: _listening ? 56 : 44,
        decoration: BoxDecoration(
          color: _listening
              ? (_cancelling ? Colors.grey.shade700 : Colors.redAccent)
              : AppColors.elevatedDark,
          borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        ),
        child: Icon(
          _cancelling ? Icons.delete_outline : (_listening ? Icons.mic : Icons.mic_none_rounded),
          color: _listening
              ? Colors.white
              : (widget.enabled
                  ? AppColors.textMutedDark
                  : AppColors.textMutedDark.withOpacity(0.4)),
          size: _listening ? 26 : 22,
        ),
      ),
    );
  }

  Widget _buildListeningOverlay() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.elevatedDark,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        border: Border.all(
          color: _cancelling ? Colors.grey : AppColors.primary,
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Icon(
            _cancelling ? Icons.cancel_outlined : Icons.mic,
            color: _cancelling ? Colors.grey : Colors.redAccent,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _cancelling
                ? const Text(
                    'Relâchez pour annuler',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  )
                : WaveformIndicator(levels: _voice.soundLevels),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Icon(Icons.arrow_back, color: Colors.grey, size: 14),
          const SizedBox(width: 4),
          const Text(
            'Glissez pour annuler',
            style: TextStyle(color: Colors.grey, fontSize: 11),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: AppSpacing.screenPaddingH,
        right: AppSpacing.md,
        top: AppSpacing.sm,
        bottom: MediaQuery.of(context).padding.bottom + AppSpacing.sm,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceDark,
        border: Border(top: BorderSide(color: AppColors.borderDark)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_listening && _liveTranscript.isNotEmpty && !_cancelling)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(
                _liveTranscript,
                style: const TextStyle(
                  color: AppColors.textMutedDark,
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _listening
                    ? _buildListeningOverlay()
                    : TextField(
                        controller: _controller,
                        enabled: widget.enabled,
                        maxLines: 5,
                        minLines: 1,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        style: const TextStyle(
                          color: AppColors.textPrimaryDark,
                          fontSize: 15,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Écrivez un message...',
                          hintStyle: const TextStyle(color: AppColors.textMutedDark),
                          filled: true,
                          fillColor: AppColors.elevatedDark,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                        onChanged: (v) =>
                            setState(() => _hasText = v.trim().isNotEmpty),
                      ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _buildTrailingButton(),
            ],
          ),
        ],
      ),
    );
  }
}
