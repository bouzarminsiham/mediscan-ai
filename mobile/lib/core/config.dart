// Adresse du backend. Se change sans modifier le code :
// flutter run -d chrome --dart-define=API_URL=http://autre-adresse:8000
const String kApiBaseUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://localhost:8000',
);
