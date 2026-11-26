import 'package:flutter/material.dart';
import '../models/ventilator_data.dart';
import '../utils/clinical_formatters.dart';

class VentilatorVariableCard extends StatelessWidget {
  final Variable variable;

  const VentilatorVariableCard({super.key, required this.variable});

  @override
  Widget build(BuildContext context) {
    final friendlyName = ClinicalFormatters.translateParameter(variable.name);
    final friendlyUnit = ClinicalFormatters.translateUnit(variable.unit);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              friendlyName,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                variable.value,
                style: const TextStyle(
                  color: Colors.lightBlueAccent,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (friendlyUnit.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                friendlyUnit,
                style: TextStyle(
                  fontSize: 11.5,
                  color: Colors.grey.shade400,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
