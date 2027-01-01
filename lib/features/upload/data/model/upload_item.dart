typedef UploadItem = ({
  String uniqueKey,
  String name,
  String date,
  String status,
  DateTime? uploadedAt,
});

typedef UploadResult = ({
  List<UploadItem> succeeded,
  List<({UploadItem item, Object error})> failed,
});
