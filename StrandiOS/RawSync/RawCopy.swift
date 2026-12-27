#if os(iOS)
import Foundation

/// Looks a string up in `RawCopy.xcstrings` (French and English) for the server-copy screen.
func rawCopy(_ key: String.LocalizationValue) -> String {
    String(localized: key, table: "RawCopy", bundle: .main, locale: AppLanguage.activeLocale)
}

/// The Noop server answers in French and the package carries French default errors. When NOOP runs
/// in another language, the messages we know are shown in English; an unknown server message is shown
/// as it arrived rather than replaced by an invented one.
func rawErrorMessage(_ message: String) -> String {
    if message.isEmpty {
        return rawCopy("Server unreachable. Check your connection, then try again.")
    }
    if AppLanguage.activeLocale.identifier.lowercased().hasPrefix("fr") {
        return message
    }
    switch message {
    case "Adresse invalide. Exemple : noop.example.com":
        return rawCopy("Invalid address. Example: noop.example.com")
    case "Serveur injoignable. Vérifie ta connexion, puis réessaie.":
        return rawCopy("Server unreachable. Check your connection, then try again.")
    case "Le serveur a répondu quelque chose d'inattendu.":
        return rawCopy("The server answered something unexpected.")
    case "Session terminée.", "Session expirée. Reconnecte-toi.":
        return rawCopy("Session expired. Reconnect yourself.")
    case "Connexion requise.":
        return rawCopy("Connection required.")
    case "Trop d'essais. Attends quelques minutes.":
        return rawCopy("Too many attempts. Wait a few minutes.")
    case "E-mail ou mot de passe incorrect.":
        return rawCopy("Wrong e-mail or password.")
    case "Envoi trop volumineux.":
        return rawCopy("Upload too large.")
    case "Fichier abîmé pendant l'envoi.":
        return rawCopy("File damaged during upload.")
    case "Fichier vide.":
        return rawCopy("Empty file.")
    case "Plus assez de place sur le serveur.":
        return rawCopy("Not enough space on the server.")
    case "Demande invalide.":
        return rawCopy("Invalid request.")
    case "Impossible de préparer la session pour le trousseau.":
        return rawCopy("Couldn't prepare the session for the Keychain.")
    default:
        if message.hasPrefix("Le serveur a refusé la demande") {
            return rawCopy("The server refused the request.")
        }
        if message.hasPrefix("Impossible d'enregistrer la session dans le trousseau") {
            return rawCopy("Couldn't save the session in the Keychain.")
        }
        return message
    }
}
#endif
