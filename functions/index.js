const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {defineSecret, defineString} = require("firebase-functions/params");
const {initializeApp} = require("firebase-admin/app");
const {getMessaging} = require("firebase-admin/messaging");
const {getFirestore, FieldValue} = require("firebase-admin/firestore");

initializeApp();

// ---------------------------------------------------------------------------
// Push notification when new content is published (unchanged).
// Fires whenever a content_items document is created. Publishes to the
// "new_content" topic every signed-in device subscribes to on sign-in.
// A big playlist import creates many documents at once, so this only
// notifies for items that are not part of an import (no playlistId).
// ---------------------------------------------------------------------------
exports.notifyOnNewContent = onDocumentCreated(
    "content_items/{contentId}",
    async (event) => {
      const data = event.data?.data();
      if (!data || data.playlistId) return;

      await getMessaging().send({
        topic: "new_content",
        notification: {
          title: "New on REVA",
          body: data.title || "New content is now available.",
        },
        data: {contentId: event.params.contentId},
      });
    },
);

// ---------------------------------------------------------------------------
// Playlist import (admin only). The YouTube API key is a Firebase secret and
// never reaches the app.
//   firebase functions:secrets:set YOUTUBE_API_KEY
//   put ADMIN_UID=<your uid> in functions/.env (see .env.example)
// ---------------------------------------------------------------------------
const youtubeKey = defineSecret("YOUTUBE_API_KEY");
const adminUid = defineString("ADMIN_UID");

const PAGES = ["discovery", "healing"];
const TOPICS = ["understanding", "triggers", "body", "inner_child",
  "relationships", "family", "narcissistic_abuse", "addiction", "rebuilding"];

// Same keyword rules as tools/build_catalog.py, so the website and the app
// file videos identically.
const TOPIC_RULES = [
  ["narcissistic_abuse", ["narcissis", "gaslight", "abusive partner", "toxic relationship"]],
  ["family", ["no-contact", "no contact", "estrange", "dysfunctional famil", "parents", "mother", "father", "sibling", "family"]],
  ["inner_child", ["inner child", "parts work", "reparent", "re-parent", "internal family"]],
  ["triggers", ["trigger", "flashback", "emotional regulation", "dysregulat", "panic", "overwhelm"]],
  ["body", ["nervous system", "somatic", "polyvagal", "vagus", "breath", "body"]],
  ["addiction", ["addict", "substance", "alcohol", "coping mechanism"]],
  ["relationships", ["relationship", "attachment", "codepend", "boundar", "people pleas", "people-pleas", "trust"]],
  ["rebuilding", ["recover", "heal", "rebuild", "identity", "self-worth", "self worth", "reclaim", "moving forward", "reconnect"]],
];
const HEALING_WORDS = ["heal", "recover", "how to", "tools", "practice", "exercise", "steps",
  "regulat", "reparent", "re-parent", "rebuild", "coping", "ways to", "technique"];

function classify(...texts) {
  for (const text of texts) {
    const low = (text || "").toLowerCase();
    for (const [topic, words] of TOPIC_RULES) {
      if (words.some((w) => low.includes(w))) {
        return [HEALING_WORDS.some((w) => low.includes(w)) ? "healing" : "discovery", topic];
      }
    }
  }
  const low = texts.map((t) => t || "").join(" ").toLowerCase();
  return [HEALING_WORDS.some((w) => low.includes(w)) ? "healing" : "discovery", "understanding"];
}

async function ytGet(path, params, key) {
  const query = new URLSearchParams({...params, key}).toString();
  const response = await fetch(`https://www.googleapis.com/youtube/v3/${path}?${query}`);
  const body = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(body?.error?.message || `HTTP ${response.status}`);
  return body;
}

async function fetchPlaylist(playlistId, key) {
  const info = await ytGet("playlists", {part: "snippet", id: playlistId}, key);
  if (!info.items || !info.items.length) {
    throw new Error("playlist not found (check the full link was copied), or it is private");
  }
  const title = info.items[0].snippet.title.trim();

  const ids = [];
  let pageToken;
  do {
    const params = {part: "contentDetails", playlistId, maxResults: "50"};
    if (pageToken) params.pageToken = pageToken;
    const page = await ytGet("playlistItems", params, key);
    for (const item of page.items || []) {
      const id = item.contentDetails?.videoId;
      if (id && !ids.includes(id)) ids.push(id);
    }
    pageToken = page.nextPageToken;
  } while (pageToken);

  const details = new Map();
  for (let i = 0; i < ids.length; i += 50) {
    const chunk = ids.slice(i, i + 50);
    const data = await ytGet("videos", {part: "snippet,status", id: chunk.join(",")}, key);
    for (const video of data.items || []) details.set(video.id, video);
  }

  const videos = [];
  let unavailable = 0;
  ids.forEach((id, index) => {
    const video = details.get(id);
    if (!video || video.status?.privacyStatus !== "public") {
      unavailable++;
      return;
    }
    videos.push({
      id,
      title: (video.snippet.title || "").trim(),
      creator: (video.snippet.channelTitle || "").trim(),
      creatorUrl: `https://www.youtube.com/channel/${video.snippet.channelId}`,
      thumb: `https://i.ytimg.com/vi/${id}/hqdefault.jpg`,
      position: index + 1,
      embeddable: video.status?.embeddable !== false,
    });
  });
  return {title, videos, unavailable};
}

exports.importPlaylists = onCall(
    {secrets: [youtubeKey], timeoutSeconds: 540, memory: "512MiB"},
    async (request) => {
      if (!request.auth || request.auth.uid !== adminUid.value()) {
        throw new HttpsError("permission-denied", "Admins only.");
      }
      const data = request.data || {};
      const page = data.page || "auto";
      const topic = data.topic || "auto";
      const dryRun = data.dryRun !== false;
      const urls = Array.isArray(data.playlistUrls) ? data.playlistUrls.slice(0, 80) : [];

      if (!urls.length) throw new HttpsError("invalid-argument", "No playlist links given.");
      if (page !== "auto" && !PAGES.includes(page)) throw new HttpsError("invalid-argument", "Bad section.");
      if (topic !== "auto" && !TOPICS.includes(topic)) throw new HttpsError("invalid-argument", "Bad topic.");

      const db = getFirestore();
      const col = db.collection("content_items");
      const results = [];
      let added = 0;
      const seen = new Set();

      for (const link of urls) {
        const idMatch = String(link).match(/[?&]list=([\w-]+)/);
        if (!idMatch) {
          results.push({link, error: "no playlist id in this link"});
          continue;
        }
        const playlistId = idMatch[1];
        let playlist;
        try {
          playlist = await fetchPlaylist(playlistId, youtubeKey.value());
        } catch (error) {
          results.push({link, error: error.message});
          continue;
        }

        // which videos already exist (by video id)
        const ids = playlist.videos.map((v) => v.id);
        const existing = new Set();
        for (let i = 0; i < ids.length; i += 30) {
          const snap = await col.where("youtubeId", "in", ids.slice(i, i + 30)).get();
          snap.forEach((doc) => existing.add(doc.get("youtubeId")));
        }

        const topics = {};
        let newCount = 0;
        let batch = db.batch();
        let inBatch = 0;
        const creators = new Set();

        for (const video of playlist.videos) {
          creators.add(video.creator);
          if (existing.has(video.id) || seen.has(video.id)) continue;
          seen.add(video.id);

          const [autoPage, autoTopic] = classify(video.title, playlist.title);
          const chosenPage = page === "auto" ? autoPage : page;
          const chosenTopic = topic === "auto" ? autoTopic : topic;
          topics[chosenTopic] = (topics[chosenTopic] || 0) + 1;
          newCount++;

          if (!dryRun) {
            batch.set(col.doc(), {
              title: video.title,
              description: "",
              type: "video",
              sourceType: "youtube",
              category: chosenPage,
              tags: [],
              topic: chosenTopic,
              creator: video.creator,
              creatorUrl: video.creatorUrl,
              thumbnailUrl: video.thumb,
              externalUrl: `https://www.youtube.com/watch?v=${video.id}`,
              youtubeId: video.id,
              series: playlist.title,
              playlistId,
              position: video.position,
              embeddable: video.embeddable,
              createdAt: FieldValue.serverTimestamp(),
            });
            added++;
            if (++inBatch === 400) {
              await batch.commit();
              batch = db.batch();
              inBatch = 0;
            }
          }
        }
        if (!dryRun && inBatch > 0) await batch.commit();

        results.push({
          link,
          title: playlist.title,
          creator: [...creators].join(", "),
          newCount,
          existingCount: playlist.videos.length - newCount,
          unavailable: playlist.unavailable,
          topics,
        });
      }
      return {playlists: results, added};
    },
);
