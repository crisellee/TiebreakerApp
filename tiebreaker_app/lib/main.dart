import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_fonts/google_fonts.dart';

void main() => runApp(const TiebreakerApp());

class TiebreakerApp extends StatelessWidget {
  const TiebreakerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
      ),
      home: const DecisionScreen(),
    );
  }
}

class DecisionScreen extends StatefulWidget {
  const DecisionScreen({super.key});

  @override
  State<DecisionScreen> createState() => _DecisionScreenState();
}

class _DecisionScreenState extends State<DecisionScreen> {
  final TextEditingController _controller = TextEditingController();

  String sectionProsCons = "";
  String sectionTable = "";
  String sectionSWOT = "";
  String sectionVerdict = "";

  bool _isLoading = false;

  // ⚠️ REPLACE THIS WITH YOUR GEMINI API KEY
  final String _apiKey = "";

  bool _isValidInput(String input) {
    final lower = input.toLowerCase();
    return lower.contains(' vs ') || lower.contains(' or ') || lower.contains(' o ');
  }

  Future<void> _generateTiebreaker() async {
    final input = _controller.text.trim();
    if (input.isEmpty) return;

    if (!_isValidInput(input)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Format error: Gamitin ang 'vs' o 'or' (e.g. Boracay vs Siargao)"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      sectionProsCons = "";
      sectionTable = "";
      sectionSWOT = "";
      sectionVerdict = "";
    });

    try {
      // Ginamit natin ang gemini-1.5-flash para sa mas stable na response
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey);

      final prompt = """
      The user is making a decision about: "$input".
      
      Please provide exactly 4 sections separated by the delimiter '###SPLIT###'. 
      STRICTLY FOLLOW THE ORDER OF SECTIONS BELOW:
      
      Section 1: Detailed Pros and Cons list (3-5 points each) with emojis.
      ###SPLIT###
      Section 2: A Markdown Comparison Table comparing the main alternatives side-by-side.
      ###SPLIT###
      Section 3: A Professional 2x2 SWOT Matrix formatted ONLY as a Markdown Table. 
      STRICT RULES:
      - Use ONLY a 2-column Markdown table.
      - Occupy all horizontal space.
      - Provide exactly 5 numbered points (1. to 5.) for EVERY cell.
      - Use <br> for every line break inside cells.

      Structure for SWOT:
      | 🟢 STRENGTHS | 🔴 WEAKNESSES |
      | :--- | :--- |
      | **Option A:** <br> 1. Point <br> 2. Point <br> 3. Point <br> 4. Point <br> 5. Point <br><br> **Option B:** <br> 1. Point <br> 2. Point <br> 3. Point <br> 4. Point <br> 5. Point | 1. Point <br> 2. Point <br> 3. Point <br> 4. Point <br> 5. Point |
      | **🔵 OPPORTUNITIES** | **🟠 THREATS** |
      | 1. Point <br> 2. Point <br> 3. Point <br> 4. Point <br> 5. Point | 1. Point <br> 2. Point <br> 3. Point <br> 4. Point <br> 5. Point |

      ###SPLIT###
      Section 4: AI Verdict Suggestion. Recommend the winner clearly and explain why. 
      Add Note: "Paalala: Ito ay gabay lamang. Ang huling desisyon ay nasa sa iyo."
      """;

      final response = await model.generateContent([Content.text(prompt)]);
      final rawText = response.text ?? "";
      final parts = rawText.split('###SPLIT###');

      setState(() {
        // Ina-assign ang bawat part base sa pagkakasunod-sunod na hiningi sa prompt
        sectionProsCons = parts.isNotEmpty ? parts[0].trim() : "No data.";
        sectionTable = parts.length > 1 ? parts[1].trim() : "No data.";
        sectionSWOT = parts.length > 2 ? parts[2].trim() : "No data.";
        sectionVerdict = parts.length > 3 ? parts[3].trim() : "No data.";
        _isLoading = false;
      });
    } catch (e) {
      setState(() { _isLoading = false; });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: ${e.toString()}")),
      );
    }
  }

  // Pinanatili ang iyong _showVerdictSheet at build UI...
  void _showVerdictSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(25, 20, 25, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 25),
            Text("AI Verdict Suggestion 🏆", style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.cyanAccent)),
            const SizedBox(height: 15),
            MarkdownBody(
              data: sectionVerdict,
              styleSheet: MarkdownStyleSheet(p: const TextStyle(fontSize: 14, height: 1.5, color: Colors.white70)),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.cyanAccent, foregroundColor: Colors.black),
                onPressed: () => Navigator.pop(context),
                child: const Text("Understood", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0F172A), Color(0xFF1E293B), Colors.black],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SizedBox(height: 30),
                Text("Tiebreaker AI", style: GoogleFonts.outfit(fontSize: 34, fontWeight: FontWeight.bold, color: Colors.white)),
                Text("Smart 2x2 Matrix Analysis", style: TextStyle(color: Colors.cyanAccent.withOpacity(0.8), letterSpacing: 1.5, fontSize: 12)),
                const SizedBox(height: 30),
                _buildInputBox(),
                const SizedBox(height: 25),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator(color: Colors.cyanAccent))
                      : sectionProsCons.isEmpty
                      ? _buildPlaceholder()
                      : DefaultTabController(
                    length: 3,
                    child: Column(
                      children: [
                        TabBar(
                          indicatorColor: Colors.cyanAccent,
                          labelColor: Colors.cyanAccent,
                          unselectedLabelColor: Colors.white30,
                          tabs: const [
                            Tab(text: "Pros/Cons"),
                            Tab(text: "Table"),
                            Tab(text: "SWOT Matrix"),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Expanded(
                          child: TabBarView(
                            children: [
                              _buildMarkdownView(sectionProsCons),
                              _buildMarkdownView(sectionTable),
                              _buildMarkdownView(sectionSWOT, isSWOT: true),
                            ],
                          ),
                        ),
                        if (sectionVerdict.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 15, bottom: 10),
                            child: ElevatedButton.icon(
                              onPressed: _showVerdictSheet,
                              icon: const Icon(Icons.psychology_outlined),
                              label: const Text("Still can't decide? Click for AI Verdict"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.cyanAccent.withOpacity(0.1),
                                foregroundColor: Colors.cyanAccent,
                                side: const BorderSide(color: Colors.cyanAccent, width: 0.5),
                                minimumSize: const Size(double.infinity, 50),
                              ),
                            ),
                          )
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputBox() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: TextField(
        controller: _controller,
        style: const TextStyle(color: Colors.white),
        onSubmitted: (value) => _generateTiebreaker(), // Enter key support
        decoration: InputDecoration(
          hintText: "E.g. iPhone 15 vs Samsung S24",
          hintStyle: const TextStyle(color: Colors.white24),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(20),
          suffixIcon: IconButton(
            icon: const Icon(Icons.bolt_rounded, color: Colors.cyanAccent),
            onPressed: _generateTiebreaker,
          ),
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return const Center(
      child: Opacity(
        opacity: 0.2,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.psychology_outlined, size: 100, color: Colors.white),
            SizedBox(height: 15),
            Text("Enter a comparison (vs) to begin", textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildMarkdownView(String content, {bool isSWOT = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Markdown(
        data: content,
        styleSheet: MarkdownStyleSheet(
          p: const TextStyle(color: Colors.white, fontSize: 13, height: 1.6),
          tableBorder: TableBorder.all(color: Colors.white24, width: 1.0),
          tableHead: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 13),
          tableBody: const TextStyle(color: Colors.white70, fontSize: 12),
          tableCellsPadding: const EdgeInsets.all(12),
          tableColumnWidth: isSWOT ? const FlexColumnWidth(1) : const IntrinsicColumnWidth(),
          listBullet: const TextStyle(color: Colors.cyanAccent),
          strong: const TextStyle(color: Colors.cyanAccent),
        ),
      ),
    );
  }
}