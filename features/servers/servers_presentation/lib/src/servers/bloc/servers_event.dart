/// Events accepted by `ServersBloc`.
sealed class ServersEvent {
  const ServersEvent();
}

/// Loads the profiles, resolves the active one, and tests every connection
/// in parallel (S8).
class ServersLoadRequested extends ServersEvent {
  const ServersLoadRequested();
}

/// Re-tests the connection of the profile [id] on demand.
class ServerTestRequested extends ServersEvent {
  const ServerTestRequested(this.id);

  final String id;
}

/// Adds a profile. Values arrive pre-validated by the edit dialog (S7).
class ServerAddSubmitted extends ServersEvent {
  const ServerAddSubmitted({
    required this.name,
    required this.url,
    this.token = '',
  });

  final String name;
  final String url;

  /// The API token typed in the dialog; empty saves none.
  final String token;
}

/// Updates the name, URL and token of the existing profile [id].
class ServerEditSubmitted extends ServersEvent {
  const ServerEditSubmitted({
    required this.id,
    required this.name,
    required this.url,
    this.token,
  });

  final String id;
  final String name;
  final String url;

  /// The API token typed in the dialog: null keeps the saved token and an
  /// empty string removes it.
  final String? token;
}

/// Deletes the profile [id] after the user confirmed the dialog.
class ServerDeleteConfirmed extends ServersEvent {
  const ServerDeleteConfirmed(this.id);

  final String id;
}

/// Makes the profile [id] the active server (S10: the app reloads its
/// dependencies when this lands in state).
class ServerActivateRequested extends ServersEvent {
  const ServerActivateRequested(this.id);

  final String id;
}
