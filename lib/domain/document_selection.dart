/// Cursor or selected range, in UTF-16 offsets. -1 means no cursor was placed.
class DocumentSelection {
  final int base;
  final int extent;

  const DocumentSelection(this.base, this.extent);
  const DocumentSelection.none() : this(-1, -1);

  DocumentSelection clampTo(int length) => DocumentSelection(
        base.clamp(0, length).toInt(),
        extent.clamp(0, length).toInt(),
      );

  @override
  bool operator ==(Object other) =>
      other is DocumentSelection && other.base == base && other.extent == extent;

  @override
  int get hashCode => Object.hash(base, extent);

  @override
  String toString() => 'DocumentSelection($base, $extent)';
}
