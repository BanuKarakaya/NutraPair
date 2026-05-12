import Foundation

/// Project values from Supabase → Project Settings → API.
/// The anon key is safe to ship in the app; RLS protects data.
enum SupabaseConfig {
    static let url = URL(string: "https://lqoqyvnyemgnxtdpcmxo.supabase.co")!
    static let anonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imxxb3F5dm55ZW1nbnh0ZHBjbXhvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzg1MTk3MTksImV4cCI6MjA5NDA5NTcxOX0.YwpXHJMlgnhPsVSBCbJS4I3Ni437spIJC6xbj7U2wOY"
}
