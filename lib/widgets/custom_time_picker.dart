import 'package:flutter/material.dart';

class CustomTimePickerWidget extends StatefulWidget {
  final TimeOfDay initialTime;
  final ValueChanged<TimeOfDay> onTimeChanged;
  final String title;

  const CustomTimePickerWidget({
    super.key,
    required this.initialTime,
    required this.onTimeChanged,
    this.title = "Selecciona Hora",
  });

  @override
  State<CustomTimePickerWidget> createState() => _CustomTimePickerWidgetState();
}

class _CustomTimePickerWidgetState extends State<CustomTimePickerWidget> {
  late TextEditingController _hourController;
  late TextEditingController _minuteController;
  late int _currentHour;
  late int _currentMinute;

  @override
  void initState() {
    super.initState();
    _currentHour = widget.initialTime.hour;
    _currentMinute = widget.initialTime.minute;

    _hourController = TextEditingController(text: _currentHour.toString().padLeft(2, '0'));
    _minuteController = TextEditingController(text: _currentMinute.toString().padLeft(2, '0'));
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  void _updateTime(int h, int m) {
    // Validaciones básicas
    if (h < 0) h = 0;
    if (h > 23) h = 23;
    if (m < 0) m = 0;
    if (m > 59) m = 59;

    setState(() {
      _currentHour = h;
      _currentMinute = m;
      _hourController.text = h.toString().padLeft(2, '0');
      _minuteController.text = m.toString().padLeft(2, '0');

      // Notificar al padre inmediatamente
      widget.onTimeChanged(TimeOfDay(hour: h, minute: m));
    });
  }

  void _incrementHour() => _updateTime(_currentHour + 1, _currentMinute);
  void _decrementHour() => _updateTime(_currentHour - 1, _currentMinute);
  void _incrementMinute() => _updateTime(_currentHour, _currentMinute + 5); // Saltos de 5 min
  void _decrementMinute() => _updateTime(_currentHour, _currentMinute - 5);

  // Maneja la entrada manual del teclado
  void _onHourSubmitted(String value) {
    int? hour = int.tryParse(value);
    if (hour != null) {
      _updateTime(hour, _currentMinute);
    } else {
      // Si no es un número válido, resetear a valor actual o 00
      _hourController.text = _currentHour.toString().padLeft(2, '0');
    }
  }

  void _onMinuteSubmitted(String value) {
    int? minute = int.tryParse(value);
    if (minute != null) {
      _updateTime(_currentHour, minute);
    } else {
      _minuteController.text = _currentMinute.toString().padLeft(2, '0');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0D233D))),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Selector de Horas
              Column(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_upward, color: Color(0xFF0D233D)),
                    onPressed: _incrementHour,
                  ),
                  SizedBox(
                    width: 80,
                    height: 60,
                    child: TextField(
                      controller: _hourController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0D233D)),
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        isDense: true,
                      ),
                      onChanged: (value) {
                        // Permitir escritura libre pero validar al salir o cambiar foco
                        if (value.isEmpty) return;
                        int? h = int.tryParse(value);
                        if (h != null && h >= 0 && h <= 23) {
                          _currentHour = h;
                        }
                      },
                      onSubmitted: _onHourSubmitted,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_downward, color: Color(0xFF0D233D)),
                    onPressed: _decrementHour,
                  ),
                ],
              ),

              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Text(":", style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Color(0xFF0D233D))),
              ),

              // Selector de Minutos
              Column(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_upward, color: Color(0xFF0D233D)),
                    onPressed: _incrementMinute,
                  ),
                  SizedBox(
                    width: 80,
                    height: 60,
                    child: TextField(
                      controller: _minuteController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0D233D)),
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        isDense: true,
                      ),
                      onChanged: (value) {
                        if (value.isEmpty) return;
                        int? m = int.tryParse(value);
                        if (m != null && m >= 0 && m <= 59) {
                          _currentMinute = m;
                        }
                      },
                      onSubmitted: _onMinuteSubmitted,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_downward, color: Color(0xFF0D233D)),
                    onPressed: _decrementMinute,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text("Puedes escribir la hora directamente o usar las flechas.", style: TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancelar", style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: () {
            // Asegurar valores finales antes de cerrar
            _onHourSubmitted(_hourController.text);
            _onMinuteSubmitted(_minuteController.text);
            Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0D233D),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text("Aceptar", style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}