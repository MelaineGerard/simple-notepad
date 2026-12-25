import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:simple_notepad/application/ports/document_printer.dart';

class PdfDocumentPrinter implements DocumentPrinter {
  @override
  Future<void> printText(String text) async {
    final doc = pw.Document();
    final lines = text.split(RegExp(r'\r?\n'));

    doc.addPage(
      pw.MultiPage(
        build: (pw.Context context) => lines.map((line) => pw.Paragraph(text: line)).toList(),
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
    );
  }
}
