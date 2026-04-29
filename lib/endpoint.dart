// Authentication endpoints
const String loginApi = 'login'; // POST to https://purtainet.com/login
const String registerApi = 'register';
const String sendPasswordResetLinkApi = 'send-reset-link';
const String resetPasswordApi = 'reset-password';
const String logoutApi = 'logout';

// Email Management APIs
const String readEmailSummaryApi = 'read-email-summary';
const String readEmailByFolderApi = 'read-email-by-folder';
const String readEmailBodyContentApi = 'read-email-body-content';
const String sendEmailApi = 'send-email';
const String uploadAttachmentApi = 'upload-attachment';

const String frontresetUrl =
    'http://localhost:3000/authentication/reset-password';

// Chat API endpoints - Updated to match the correct API endpoints from the user
const String getAllUsersApi = 'get-all-users';
const String getWssConnectionApi = 'get-wss-conn'; // WebSocket endpoint
const String sendMessageApi = 'send-message';
const String getMessagesApi = 'get-messages';
const String createGroupApi = 'create-group';
const String getGroupsApi = 'get-groups'; // Added missing endpoint
const String sendGroupMessageApi = 'send-group-message';
const String getGroupMessagesHistoryApi = 'get-group-messages';

// ADD THESE NEW REMINDER API ENDPOINTS
const String getReminderTypesApi = 'get-reminder-types';
const String getUsersListApi = 'get-users-list';
const String addReminderApi = 'add-reminder';
const String getRemindersByUserApi = 'get-reminder-by-userid';
const String editReminderApi = 'edit-reminder';
const String deleteReminderApi = 'delete-reminder';

// Ticket API endpoints
const String getTicketsListApi = 'get_lists';
const String getTicketByIdApi = 'get-ticket-by-id';
const String createTicketApi = 'create-ticket';
const String updateTicketApi = 'update-ticket';
const String deleteTicketApi = 'delete-ticket';
const String addTicketCommentApi = 'add-ticket-comment';
const String getTicketCommentsApi = 'get-ticket-comments';
const String uploadTicketAttachmentApi = 'upload-ticket-attachment';

// const String loginapi = 'login';
// const String readEmailSummaryApi = 'read-email-summary';
// const String readEmailByFolderApi = "read-email-by-folder";
// const String readEmailBodyContentApi = "read-email-body-content";
// const String sendEmailApi = "send-email";
// const String uploadAttachmentApi = "upload-attachment";
// const String registerApi = 'register';
