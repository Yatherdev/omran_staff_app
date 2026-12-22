part of 'employee_repository.dart';

// ---------------------------------------------------------------------------
// Photo annotations + sending unit notes to the customer chat.
// ---------------------------------------------------------------------------

/// يعلّم دبوس جديد على صورة («add_photo_annotation»).
Future<void> staffAddPhotoAnnotation({
  required String photoId,
  required double x,
  required double y,
  required String text,
}) {
  return Supabase.instance.client
      .rpc('add_photo_annotation', params: {
        'p_photo_id': photoId,
        'p_x': x,
        'p_y': y,
        'p_text': text,
      })
      .timeout(const Duration(seconds: 10));
}

/// يبعت ملاحظات وحدة للعميل: رسالة واحدة بمحتوى كل الدبابيس + تعليم
/// الدبابيس اللي اتبعتت. [clientMsgId] ثابت بين محاولات الإعادة عشان
/// الرسالة متتكررش.
Future<void> staffSendUnitPhotoNotes({
  required String orderId,
  required String unitName,
  required List<String> pinTexts,
  required List<String> photoIds,
  required String clientMsgId,
}) async {
  final client = Supabase.instance.client;
  const wait = Duration(seconds: 20);

  final conversationId = await client.rpc(
    'ensure_request_conversation',
    params: {'p_request_id': orderId},
  ).timeout(wait);

  final body = StringBuffer('ملاحظات على صور «${unitName.isEmpty ? '—' : unitName}»:');
  for (var i = 0; i < pinTexts.length; i++) {
    body.write('\n${formatNumberAr(i + 1)}. ${pinTexts[i]}');
  }

  await client.rpc('send_chat_message', params: {
    'p_conversation_id': conversationId,
    'p_body': body.toString(),
    'p_kind': 'text',
    'p_media_path': null,
    'p_client_msg_id': clientMsgId,
    'p_internal': false,
  }).timeout(wait);

  for (final photoId in photoIds) {
    await client.rpc('send_photo_annotations', params: {
      'p_photo_id': photoId,
    }).timeout(wait);
  }
}
