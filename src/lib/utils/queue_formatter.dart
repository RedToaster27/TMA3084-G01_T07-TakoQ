String formatQueueNo(int queueNo) {
  final safeValue = queueNo < 0 ? 0 : queueNo;
  return '#${safeValue.toString().padLeft(3, '0')}';
}
