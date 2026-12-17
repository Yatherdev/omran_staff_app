part of 'employee_repository.dart';


// ---------------------------------------------------------------------------
// Employee comm actions (chat / complaints / notifications / tasks).
// ---------------------------------------------------------------------------

/// يقفل محادثة الطلب («close_conversation»).
Future<void> staffCloseConversation(String conversationId) {
  return Supabase.instance.client.rpc('close_conversation', params: {
    'p_conversation_id': conversationId,
    'p_reason': null,
  }).timeout(const Duration(seconds: 20));
}

/// يبعت رسالة في محادثة. [kind]/[mediaPath] للصور والملفات، ونص عادي من غيرهم.
Future<void> staffSendChatMessage({
  required String conversationId,
  String? body,
  required bool internal,
  required String clientMsgId,
  String? kind,
  String? mediaPath,
}) {
  final params = <String, dynamic>{
    'p_conversation_id': conversationId,
    'p_body': body,
    'p_client_msg_id': clientMsgId,
    'p_internal': internal,
  };
  if (kind != null) params['p_kind'] = kind;
  if (mediaPath != null) params['p_media_path'] = mediaPath;
  return Supabase.instance.client
      .rpc('send_chat_message', params: params)
      .timeout(const Duration(seconds: 20));
}

/// يرفع مرفق محادثة على chat-media ويرجّع مساره.
Future<String> staffUploadChatMedia({
  required String conversationId,
  required String clientMsgId,
  required File file,
  required String ext,
}) async {
  final path = '$conversationId/$clientMsgId.$ext';
  await Supabase.instance.client.storage
      .from('chat-media')
      .upload(path, file,
          fileOptions: const FileOptions(upsert: false))
      .timeout(const Duration(seconds: 40));
  return path;
}

/// يعلّم محادثة مقروءة للموظف («mark_conversation_read»).
Future<void> staffMarkConversationRead(String conversationId) {
  return Supabase.instance.client
      .rpc('mark_conversation_read',
          params: {'p_conversation_id': conversationId})
      .timeout(const Duration(seconds: 20));
}

/// يحدّث حالة شكوى («staff_update_complaint»).
Future<void> staffUpdateComplaint({
  required String complaintId,
  required String status,
  String? note,
}) {
  return Supabase.instance.client.rpc('staff_update_complaint', params: {
    'p_complaint_id': complaintId,
    'p_status': status,
    'p_note': note,
  }).timeout(const Duration(seconds: 20));
}

/// يعلّم إشعارات مقروءة دفعة واحدة («mark_notifications_read»).
Future<void> staffMarkNotificationsRead(List<String> ids) {
  return Supabase.instance.client
      .rpc('mark_notifications_read', params: {'p_ids': ids})
      .timeout(const Duration(seconds: 20));
}

/// يقفل مهمة («staff_close_task»).
Future<void> staffCloseTask(String taskId) {
  return Supabase.instance.client
      .rpc('staff_close_task', params: {'p_task_id': taskId})
      .timeout(const Duration(seconds: 20));
}
