import "package:flutter/material.dart";
import "package:table_calendar/table_calendar.dart";

class CalendarioWidget extends StatefulWidget {
  const CalendarioWidget({super.key});

  @override
  State<CalendarioWidget> createState() => _CalendarioWidgetState();
}

class _CalendarioWidgetState extends State<CalendarioWidget> {
  final TextEditingController _dateController = TextEditingController();
  @override
  Widget build(BuildContext context) {
    return _calendario();
  }

  Widget _calendario() {
    return SizedBox(
      width: 200,

      // padding: const EdgeInsets.all(10.0),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: TextField(
          controller: _dateController,
          decoration: InputDecoration(
            labelText: "Data",

            border: OutlineInputBorder(),

            filled: true,
            fillColor: Colors.grey[200],
            prefixIcon: Icon(Icons.calendar_today),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Colors.black),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Colors.blue),
            ),
          ),
          readOnly: true,
          onTap: () => _selecDate(context),
        ),
      ),
    );
  }

  Future<void> _selecDate(BuildContext context) async {
    DateTime? dataAtual = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );

    if (dataAtual != null) {
      setState(() {
        _dateController.text =
            "${dataAtual.day}/${dataAtual.month}/${dataAtual.year}";
      });
    }
  }

  // ignore: unused_element
  Widget _buildCalendario() {
    return TableCalendar(
      focusedDay: DateTime.now(),
      firstDay: DateTime.now(),
      lastDay: DateTime.now().add(const Duration(days: 365)),
    );
  }

  void filtro() {
    // Implementar lógica de filtro aqui
    // Exemplo: Filtrar eventos com base na data selecionada

    // ignore: avoid_print
    print("Filtro aplicado para a data: ${_dateController.text}");
  }
}
