import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'welcome_screen.dart';
import 'profile_settings_screen.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<dynamic> _animeList = [];
  final List<dynamic> _favorites = [];
  bool _isLoading = true;
  int _currentIndex = 0;
  final TextEditingController _searchCtrl = TextEditingController();

  static const List<String> _popularQueries = [
    'Jujutsu Kaisen',
    'One Piece',
    'Naruto',
    'Demon Slayer',
    'Attack on Titan',
  ];

  @override
  void initState() {
    super.initState();
    _fetchAnime('https://jikan.moe');
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _getAnimeKey(dynamic anime) {
    return anime['mal_id']?.toString() ?? anime['title']?.toString() ?? '';
  }

  bool _isFavorite(dynamic anime) {
    final key = _getAnimeKey(anime);
    return _favorites.any((item) => _getAnimeKey(item) == key);
  }

  void _toggleFavorite(dynamic anime) {
    final key = _getAnimeKey(anime);
    setState(() {
      final existingIndex = _favorites.indexWhere((item) => _getAnimeKey(item) == key);
      if (existingIndex >= 0) {
        _favorites.removeAt(existingIndex);
      } else {
        _favorites.add(anime);
      }
    });
  }

  Future<void> _fetchAnime(String url) async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _animeList = data['data'];
          _isLoading = false;
        });
      }
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  void _searchAnime(String query) {
    if (query.trim().isEmpty) {
      _fetchAnime('https://jikan.moe');
    } else {
      _fetchAnime('https://jikan.moe{Uri.encodeComponent(query)}&limit=20');
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final defaultName = user?.email?.split('@')[0] ?? 'Tamu';
    final showMainAppBar = !(_currentIndex == 3 && user != null);

    return Scaffold(
      backgroundColor: const Color(0xFF050A14),
      appBar: showMainAppBar
          ? AppBar(
              backgroundColor: const Color(0xFF0D47A1),
              title: RichText(
                text: const TextSpan(
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  children: [
                    TextSpan(text: 'anime', style: TextStyle(color: Colors.white)),
                    TextSpan(text: 'blue.', style: TextStyle(color: Color(0xFF4FC3F7))),
                  ],
                ),
              ),
              actions: [
                // StreamBuilder real-time untuk Nickname & Foto Profil di kanan atas
                if (user != null)
                  StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(user.uid)
                        .snapshots(),
                    builder: (context, snapshot) {
                      final data = snapshot.data?.data() as Map<String, dynamic>? ?? {};
                      final nickname = (data['nickname'] != null && data['nickname'].toString().isNotEmpty)
                          ? data['nickname']
                          : defaultName;
                      final photoUrl = data['photoUrl'] as String?;

                      return InkWell(
                        onTap: () => setState(() => _currentIndex = 3),
                        borderRadius: BorderRadius.circular(20),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          child: Row(
                            children: [
                              Text(
                                nickname,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 8),
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: const Color(0xFF29B6F6).withValues(alpha: 0.3),
                                backgroundImage: (photoUrl != null && photoUrl.isNotEmpty)
                                    ? NetworkImage(photoUrl)
                                    : null,
                                child: (photoUrl == null || photoUrl.isEmpty)
                                    ? const Icon(Icons.person, size: 18, color: Colors.white)
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  )
                else
                  IconButton(
                    tooltip: 'Profile Setting',
                    icon: const Icon(Icons.person_outline, color: Colors.white),
                    onPressed: () => setState(() => _currentIndex = 3),
                  ),
                IconButton(
                  tooltip: 'Keluar',
                  icon: const Icon(Icons.logout, color: Colors.white),
                  onPressed: _logout,
                ),
              ],
            )
          : null,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildHomeTab(),
          _buildSearchTab(),
          _buildFavoritesTab(),
          _buildProfileTab(user),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildSearchField({String hintText = 'Cari judul anime (misal: Jujutsu Kaisen)...'}) {
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: TextField(
        controller: _searchCtrl,
        onSubmitted: _searchAnime,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
          filled: true,
          fillColor: const Color(0xFF071B36),
          prefixIcon: const Icon(Icons.search, color: Color(0xFF4FC3F7)),
          suffixIcon: IconButton(
            icon: const Icon(Icons.clear, color: Colors.white54, size: 18),
            onPressed: () {
              _searchCtrl.clear();
              _searchAnime('');
            },
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildAnimeGrid(List<dynamic> items) {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.65,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => _buildAnimeCard(items[index]),
    );
  }

  Widget _buildAnimeCard(dynamic anime) {
    final imageUrl = anime['images']?['jpg']?['large_image_url']?.toString() ?? '';
    final title = anime['title']?.toString() ?? 'Tanpa Judul';
    final score = anime['score'] ?? '-';
    final isSaved = _isFavorite(anime);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF071B36),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  child: Image.network(
                    imageUrl,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: const Color(0xFF0D47A1).withValues(alpha: 0.25),
                      child: const Icon(Icons.broken_image_outlined, color: Colors.white38, size: 36),
                    ),
                  ),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: Material(
                    color: Colors.black.withValues(alpha: 0.55),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _toggleFavorite(anime),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(
                          isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                          size: 18,
                          color: isSaved ? const Color(0xFF4FC3F7) : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.star, color: Colors.amber, size: 14),
                    const SizedBox(width: 4),
                    Text('$score', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(
          children: [
            _buildSearchField(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF29B6F6)))
                  : _buildAnimeGrid(_animeList),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchTab() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSearchField(hintText: 'Ketik judul anime lalu tekan Enter...'),
            SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                itemCount: _popularQueries.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final query = _popularQueries[index];
                  return ActionChip(
                    label: Text(
                      query,
                      style: const TextStyle(color: Color(0xFF4FC3F7), fontSize: 12),
                    ),
                    backgroundColor: const Color(0xFF071B36),
                    side: BorderSide(color: const Color(0xFF4FC3F7).withValues(alpha: 0.35)),
                    onPressed: () {
                      _searchCtrl.text = query;
                      _searchAnime(query);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF29B6F6)))
                  : _animeList.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.search_off_rounded, size: 48, color: Colors.white30),
                              SizedBox(height: 10),
                              Text(
                                'Anime tidak ditemukan',
                                style: TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w600),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Coba cari judul lain atau pilih kata kunci di atas.',
                                style: TextStyle(color: Colors.white54, fontSize: 12.5),
                              ),
                            ],
                          ),
                        )
                      : _buildAnimeGrid(_animeList),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFavoritesTab() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: _favorites.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF071B36),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: const Icon(Icons.bookmark_border_rounded, size: 42, color: Color(0xFF4FC3F7)),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Belum ada anime favorit',
                      style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tekan ikon bookmark pada kartu anime untuk menyimpannya di sini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54, fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => setState(() => _currentIndex = 0),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF29B6F6),
                        foregroundColor: const Color(0xFF050A14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.explore_rounded, size: 18),
                      label: const Text('Jelajahi Anime', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
                    child: Text(
                      'Daftar Favorit (${_favorites.length})',
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Expanded(child: _buildAnimeGrid(_favorites)),
                ],
              ),
      ),
    );
  }

  Widget _buildProfileTab(User? user) {
    if (user != null) {
      return const ProfileSettingsScreen();
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF071B36),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF29B6F6).withValues(alpha: 0.16),
                  ),
                  child: const Icon(Icons.person_outline_rounded, size: 42, color: Color(0xFF4FC3F7)),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Masuk ke Akunmu',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Login atau daftar untuk mengatur profil, foto, dan bio akun animeblue.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white60, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: ElevatedButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const LoginScreen()),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF29B6F6),
                            foregroundColor: const Color(0xFF050A14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: const Text('Login', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: OutlinedButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const RegisterScreen()),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white24),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: const Text('Daftar', style: TextStyle(fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF071B36),
        border: Border(top: BorderSide(color: Colors.white10)),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 12,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Row(
                children: [
                  _buildNavItem(
                    index: 0,
                    label: 'Beranda',
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                  ),
                  _buildNavItem(
                    index: 1,
                    label: 'Cari',
                    icon: Icons.search_rounded,
                    activeIcon: Icons.search_rounded,
                  ),
                  _buildNavItem(
                    index: 2,
                    label: 'Favorit',
                    icon: Icons.bookmark_border_rounded,
                    activeIcon: Icons.bookmark_rounded,
                    badgeCount: _favorites.length,
                  ),
                  _buildNavItem(
                    index: 3,
                    label: 'Profil',
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData icon,
    required IconData activeIcon,
    int badgeCount = 0,
  }) {
    final isSelected = _currentIndex == index;
    final color = isSelected ? const Color(0xFF4FC3F7) : Colors.white54;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _currentIndex = index),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF29B6F6).withValues(alpha: 0.18)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(isSelected ? activeIcon : icon, color: color, size: 22),
                    if (badgeCount > 0)
                      Positioned(
                        top: -5,
                        right: -9,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1),
                          decoration: BoxDecoration(
                            color: const Color(0xFF29B6F6),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            badgeCount > 99 ? '99+' : '$badgeCount',
                            style: const TextStyle(
                              color: Color(0xFF050A14),
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}