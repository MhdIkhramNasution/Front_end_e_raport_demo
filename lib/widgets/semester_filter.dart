import 'package:flutter/material.dart';

class SemesterFilter extends StatelessWidget {
  final String selectedSemester;
  final String selectedTahunAjaran;
  final ValueChanged<String> onSemesterChanged;
  final ValueChanged<String> onTahunAjaranChanged;

  const SemesterFilter({
    super.key,
    required this.selectedSemester,
    required this.selectedTahunAjaran,
    required this.onSemesterChanged,
    required this.onTahunAjaranChanged,
  });

  static List<String> get tahunAjaranOptions {
    final now = DateTime.now();
    final List<String> years = [];
    for (int i = -1; i <= 1; i++) {
      final y = now.year + i;
      years.add('$y/${y + 1}');
    }
    return years;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: Colors.grey[100],
      child: Row(children: [
        const Icon(Icons.filter_list, size: 18, color: Colors.grey),
        const SizedBox(width: 8),
        Expanded(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selectedSemester,
              isDense: true,
              items: const [
                DropdownMenuItem(value: '1', child: Text('Semester 1', style: TextStyle(fontSize: 13))),
                DropdownMenuItem(value: '2', child: Text('Semester 2', style: TextStyle(fontSize: 13))),
              ],
              onChanged: (val) => onSemesterChanged(val!),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selectedTahunAjaran,
              isDense: true,
              items: tahunAjaranOptions
                  .map((y) => DropdownMenuItem(
                      value: y,
                      child: Text('TA $y', style: const TextStyle(fontSize: 13))))
                  .toList(),
              onChanged: (val) => onTahunAjaranChanged(val!),
            ),
          ),
        ),
      ]),
    );
  }
}
