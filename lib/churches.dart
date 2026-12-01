class Church {
  const Church(this.id, this.name);

  final String id;
  final String name;
}

const churches = [
  Church('church-1', 'J146 Olongapo'),
  Church('church-2', 'J146 Cawag'),
  Church('church-3', 'J146 Pamatawan'),
  Church('church-4', 'J146 Botolan'),
  Church('church-5', 'J146 Baliuag'),
  Church('church-6', 'J146 Caloocan'),
];

String churchName(String id) {
  for (final c in churches) {
    if (c.id == id) return c.name;
  }
  return id.isEmpty ? '—' : id;
}
