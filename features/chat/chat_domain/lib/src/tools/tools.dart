/// The wire description of a tool: what the model sees, without behavior.
///
/// `parameters` holds the JSON schema for the tool's arguments and is sent
/// verbatim to LM Studio.
class ToolSpec {
  const ToolSpec({
    required this.name,
    required this.description,
    this.parameters = const {},
  });

  final String name;

  /// Explains to the model when and how to call the tool.
  final String description;

  /// A JSON schema for the tool's arguments.
  final Map<String, Object?> parameters;
}

/// A tool the model may call during a conversation.
///
/// Implementations live in the data layer (they do I/O); the domain tool loop
/// ([SendMessage]) executes them and feeds results back to the model.
abstract interface class ChatTool {
  String get name;

  String get description;

  /// A JSON schema for the tool's arguments.
  Map<String, Object?> get parameters;

  /// Runs the tool with decoded arguments.
  ///
  /// Errors should be reported as `success: false` rather than thrown, so the
  /// model can react to the failure.
  Future<({bool success, String content})> execute(
    Map<String, Object?> arguments,
  );
}

/// Lookup over the two-way tool surface: [ToolSpec] for the model,
/// [ChatTool] for execution.
class ToolRegistry {
  ToolRegistry(Iterable<ChatTool> tools)
    : _tools = {for (final tool in tools) tool.name: tool};

  final Map<String, ChatTool> _tools;

  /// The tools to advertise to the model.
  List<ToolSpec> get specs => [
    for (final tool in _tools.values)
      ToolSpec(
        name: tool.name,
        description: tool.description,
        parameters: tool.parameters,
      ),
  ];

  ChatTool? lookup(String name) => _tools[name];
}
