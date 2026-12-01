// Sends a push notification when an admin creates an announcement or event
// with "Notify members" switched on.
//
// Deploy:  firebase deploy --only functions   (needs the Blaze plan)

const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { logger } = require("firebase-functions");
const { initializeApp } = require("firebase-admin/app");
const { getMessaging } = require("firebase-admin/messaging");

initializeApp();

// Event times are shown in the churches' local time.
const TIME_ZONE = "Asia/Manila";

// Keep in sync with Push.topicFor in lib/data/push.dart.
// churchId is "all" or a church id such as "church-1".
const topicFor = (churchId) => `posts-${churchId}`;

const NOTIFY_KINDS = new Set(["announcement", "event"]);

function truncate(text, max) {
  const t = (text || "").replace(/\s+/g, " ").trim();
  return t.length <= max ? t : `${t.slice(0, max - 1).trimEnd()}…`;
}

function eventLine(post) {
  const parts = [];
  if (post.eventAt) {
    parts.push(
      new Intl.DateTimeFormat("en-US", {
        timeZone: TIME_ZONE,
        weekday: "short",
        month: "short",
        day: "numeric",
        hour: "numeric",
        minute: "2-digit",
      }).format(post.eventAt.toDate()),
    );
  }
  if (post.location) parts.push(post.location.trim());
  return parts.join(" · ");
}

function buildNotification(post) {
  if (post.kind === "event") {
    return {
      title: `🗓 New event: ${truncate(post.title, 60)}`,
      body: eventLine(post) || truncate(post.body, 120) || "Tap to see the details.",
    };
  }
  return {
    title: `📣 ${truncate(post.title, 70)}`,
    body: truncate(post.body, 120) || "New announcement. Tap to read it.",
  };
}

exports.notifyNewPost = onDocumentCreated("announcements/{postId}", async (event) => {
  const post = event.data && event.data.data();
  if (!post || post.notify !== true || !NOTIFY_KINDS.has(post.kind)) return;

  const churchId = post.churchId || "all";
  const topic = topicFor(churchId);
  try {
    const id = await getMessaging().send({
      topic,
      notification: buildNotification(post),
      data: { postId: event.params.postId, kind: post.kind, churchId },
      android: { priority: "high", notification: { sound: "default" } },
      apns: { payload: { aps: { sound: "default" } } },
    });
    logger.info("Sent post notification", { postId: event.params.postId, topic, id });
  } catch (err) {
    logger.error("Could not send post notification", { postId: event.params.postId, topic, err });
  }
});
