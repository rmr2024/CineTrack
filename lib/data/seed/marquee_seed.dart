class MarqueeMovie {
  final int tmdbId;
  final String title;
  final String? backdropPath;
  final String? tagline;
  final double rating;

  const MarqueeMovie({
    required this.tmdbId,
    required this.title,
    this.backdropPath,
    this.tagline,
    this.rating = 0.0,
  });
}

const List<MarqueeMovie> curatedMarquee = [
  MarqueeMovie(
    tmdbId: 27205,
    title: 'Inception',
    backdropPath: '/aQvJ5WPzZgYcvDr9LhPLHSSBCJ4.jpg',
    tagline: 'Your mind is the scene of the crime',
    rating: 8.4,
  ),
  MarqueeMovie(
    tmdbId: 603,
    title: 'The Matrix',
    backdropPath: '/f89U3ADr1oiB1s9BkdIPApHZUsQ.jpg',
    tagline: 'Welcome to the real world',
    rating: 8.2,
  ),
  MarqueeMovie(
    tmdbId: 157336,
    title: 'Interstellar',
    backdropPath: '/xJHokMbljvjADYdit5fK5VQsXEG.jpg',
    tagline: 'Go beyond',
    rating: 8.4,
  ),
  MarqueeMovie(
    tmdbId: 324857,
    title: 'Spider-Man: Into the Spider-Verse',
    backdropPath: '/9nI8L2qspm7ZSGFS56zg2RJIlkn.jpg',
    tagline: 'More than one universe. More than one hero',
    rating: 8.4,
  ),
  MarqueeMovie(
    tmdbId: 244786,
    title: 'Whiplash',
    backdropPath: '/7fn624j5lj3xTme2SgiLCeuedmO.jpg',
    tagline: 'The road to greatness can take you to the edge',
    rating: 8.4,
  ),
  MarqueeMovie(
    tmdbId: 155,
    title: 'The Dark Knight',
    backdropPath: '/nMKdUUepR0i5zn0y1T4CsSB5chy.jpg',
    tagline: 'Why so serious?',
    rating: 8.5,
  ),
  MarqueeMovie(
    tmdbId: 637649,
    title: 'Wonka',
    backdropPath: '/xXBnM6uSTkp6HEdgfZt9wq0uYho.jpg',
    tagline: 'Every good thing in this world started with a dream',
    rating: 7.2,
  ),
  MarqueeMovie(
    tmdbId: 361743,
    title: 'Top Gun: Maverick',
    backdropPath: '/jeqgUeq8feC6HSwBqjZnLSJtiBL.jpg',
    tagline: 'Feel the need',
    rating: 8.3,
  ),
  MarqueeMovie(
    tmdbId: 552,
    title: 'Dune',
    backdropPath: '/jYEW5xZkZk2WTrDBMGbBFxIzBEQ.jpg',
    tagline: 'Beyond fear, destiny awaits',
    rating: 8.1,
  ),
  MarqueeMovie(
    tmdbId: 507086,
    title: 'Dune: Part Two',
    backdropPath: '/xOMo8BRK7PfcJv9JCnx7s5hj0PX.jpg',
    tagline: 'Long live the fighters',
    rating: 8.4,
  ),
];
