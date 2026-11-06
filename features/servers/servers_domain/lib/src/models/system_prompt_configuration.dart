import 'package:characters/characters.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:patch/patch.dart';

part 'system_prompt_configuration.g.dart';

/// Configuration for system prompts at global and per-model levels.
///
/// System prompts provide context and instructions to guide model behavior.
/// Per-model prompts take precedence over the global prompt.
@JsonSerializable()
class SystemPromptConfiguration {
  /// Global system prompt for all models on this server.
  ///
  /// This prompt is used for all models unless a model-specific prompt
  /// is configured.
  final String? globalPrompt;

  /// Per-model system prompts, keyed by model name.
  ///
  /// A non-blank entry takes precedence over [globalPrompt]; a blank entry
  /// is ignored.
  final Map<String, String> modelPrompts;

  const SystemPromptConfiguration({
    this.globalPrompt,
    this.modelPrompts = const {},
  });

  factory SystemPromptConfiguration.fromJson(Map<String, dynamic> json) =>
      _$SystemPromptConfigurationFromJson(json);
  Map<String, dynamic> toJson() => _$SystemPromptConfigurationToJson(this);

  /// Creates a copy of this configuration with optional field overrides.
  SystemPromptConfiguration copyWith({
    Patch<String?> globalPrompt = const Unchanged(),
    Map<String, String>? modelPrompts,
  }) {
    return SystemPromptConfiguration(
      globalPrompt: globalPrompt.resolve(this.globalPrompt),
      modelPrompts: modelPrompts ?? this.modelPrompts,
    );
  }

  /// Maximum allowed length for any prompt, in user-perceived characters
  /// (grapheme clusters), the unit Flutter's `TextField.maxLength` counts.
  ///
  /// This limit matches common LLM context limits and prevents excessively
  /// long prompts from consuming too much context.
  static const int maxPromptLength = 4096;

  /// Validates that all prompts are within the maximum length.
  ///
  /// Returns true if all prompts (global and per-model) are valid.
  bool get isValid =>
      (globalPrompt == null || _fits(globalPrompt!)) &&
      modelPrompts.values.every(_fits);

  static bool _fits(String prompt) =>
      prompt.characters.length <= maxPromptLength;

  /// Gets the effective system prompt for a specific model.
  ///
  /// Resolution order:
  /// 1. Per-model prompt (if configured and not blank)
  /// 2. Global prompt (if configured and not blank)
  /// 3. null (no prompt configured)
  ///
  /// A blank (empty or whitespace-only) prompt counts as unset, so a blank
  /// per-model entry never shadows the global prompt.
  String? getPromptForModel(String modelName) {
    final modelPrompt = modelPrompts[modelName];
    if (modelPrompt != null && modelPrompt.trim().isNotEmpty) {
      return modelPrompt;
    }
    final global = globalPrompt;
    if (global != null && global.trim().isNotEmpty) return global;
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is SystemPromptConfiguration &&
      other.globalPrompt == globalPrompt &&
      other.modelPrompts.length == modelPrompts.length &&
      modelPrompts.entries.every(
        (entry) => other.modelPrompts[entry.key] == entry.value,
      );

  @override
  int get hashCode => Object.hash(
    globalPrompt,
    Object.hashAllUnordered(
      modelPrompts.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );
}
