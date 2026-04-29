// Ticket Model based on actual API response
class TicketModel {
  final String? code;
  final String? taskId;
  final String? date;
  final String? addressCode;
  final String? addressName;
  final String? contactCode;
  final String? contactName;
  final String? contactEmail;
  final String? projectCode;
  final String? projectShortName;
  final String? ticketDetail;
  final String? inTravel;
  final String? priorityCode;
  final String? priorityName;
  final String? priorityColor;
  final String? duration;
  final String? durationStart;
  final String? durationEnd;
  final String? ticketMode;
  final String? taskListCode;
  final String? currentStatusDetails;
  final String? stageName;
  final String? statusName;
  final String? statusColor;
  final String? reportingTo;
  final String? myTag;
  final String? myTask;
  final String? taggedComment;
  final String? taggedUsersCode;
  final String? taggedUsers;
  final String? feedbackDescription;
  final String? feedbackByCode;
  final String? feedbackByName;
  final String? isDeleted;

  TicketModel({
    this.code,
    this.taskId,
    this.date,
    this.addressCode,
    this.addressName,
    this.contactCode,
    this.contactName,
    this.contactEmail,
    this.projectCode,
    this.projectShortName,
    this.ticketDetail,
    this.inTravel,
    this.priorityCode,
    this.priorityName,
    this.priorityColor,
    this.duration,
    this.durationStart,
    this.durationEnd,
    this.ticketMode,
    this.taskListCode,
    this.currentStatusDetails,
    this.stageName,
    this.statusName,
    this.statusColor,
    this.reportingTo,
    this.myTag,
    this.myTask,
    this.taggedComment,
    this.taggedUsersCode,
    this.taggedUsers,
    this.feedbackDescription,
    this.feedbackByCode,
    this.feedbackByName,
    this.isDeleted,
  });

  factory TicketModel.fromJson(Map<String, dynamic> json) {
    return TicketModel(
      code: json['code']?.toString(),
      taskId: json['task_id']?.toString(),
      date: json['date']?.toString(),
      addressCode: json['address_code']?.toString(),
      addressName: json['address_name']?.toString(),
      contactCode: json['contact_code']?.toString(),
      contactName: json['contact_name']?.toString(),
      contactEmail: json['contact_email']?.toString(),
      projectCode: json['project_code']?.toString(),
      projectShortName: json['project_short_name']?.toString(),
      ticketDetail: json['ticket_detail']?.toString(),
      inTravel: json['in_travel']?.toString(),
      priorityCode: json['priority_code']?.toString(),
      priorityName: json['priority_name']?.toString(),
      priorityColor: json['priority_color']?.toString(),
      duration: json['duration']?.toString(),
      durationStart: json['duration_start']?.toString(),
      durationEnd: json['duration_end']?.toString(),
      ticketMode: json['ticket_mode']?.toString(),
      taskListCode: json['task_list_code']?.toString(),
      currentStatusDetails: json['current_status_details']?.toString(),
      stageName: json['stage_name']?.toString(),
      statusName: json['status_name']?.toString(),
      statusColor: json['status_color']?.toString(),
      reportingTo: json['reporting_to']?.toString(),
      myTag: json['my_tag']?.toString(),
      myTask: json['my_task']?.toString(),
      taggedComment: json['tagged_comment']?.toString(),
      taggedUsersCode: json['tagged_users_code']?.toString(),
      taggedUsers: json['tagged_users']?.toString(),
      feedbackDescription: json['feedback_description']?.toString(),
      feedbackByCode: json['feedback_by_code']?.toString(),
      feedbackByName: json['feedback_by_name']?.toString(),
      isDeleted: json['is_deleted']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'task_id': taskId,
      'date': date,
      'address_code': addressCode,
      'address_name': addressName,
      'contact_code': contactCode,
      'contact_name': contactName,
      'contact_email': contactEmail,
      'project_code': projectCode,
      'project_short_name': projectShortName,
      'ticket_detail': ticketDetail,
      'in_travel': inTravel,
      'priority_code': priorityCode,
      'priority_name': priorityName,
      'priority_color': priorityColor,
      'duration': duration,
      'duration_start': durationStart,
      'duration_end': durationEnd,
      'ticket_mode': ticketMode,
      'task_list_code': taskListCode,
      'current_status_details': currentStatusDetails,
      'stage_name': stageName,
      'status_name': statusName,
      'status_color': statusColor,
      'reporting_to': reportingTo,
      'my_tag': myTag,
      'my_task': myTask,
      'tagged_comment': taggedComment,
      'tagged_users_code': taggedUsersCode,
      'tagged_users': taggedUsers,
      'feedback_description': feedbackDescription,
      'feedback_by_code': feedbackByCode,
      'feedback_by_name': feedbackByName,
      'is_deleted': isDeleted,
    };
  }
}
