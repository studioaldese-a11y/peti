const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { defineString } = require("firebase-functions/params");
const admin = require("firebase-admin");
const nodemailer = require("nodemailer");

admin.initializeApp();

// SMTP yapılandırması - Firebase parametreleri
const smtpHost = defineString("SMTP_HOST", { default: "smtp.gmail.com" });
const smtpPort = defineString("SMTP_PORT", { default: "587" });
const smtpUser = defineString("SMTP_USER", { default: "sadeceoyundun@gmail.com" });
const smtpPass = defineString("SMTP_PASS", { default: "wsve zvur usyb jnam" });
const smtpFrom = defineString("SMTP_FROM", { default: "Peti App <noreply@peti.app>" });

/**
 * verification_codes koleksiyonuna yeni doküman oluşturulduğunda tetiklenir.
 * Kullanıcıya 6 haneli doğrulama kodunu email ile gönderir.
 */
exports.sendVerificationEmail = onDocumentCreated(
  "verification_codes/{uid}",
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) {
      console.log("Veri yok, çıkılıyor.");
      return null;
    }

    const data = snapshot.data();
    const email = data.email;
    const code = data.code;
    const uid = event.params.uid;

    if (!email || !code) {
      console.log("Email veya kod eksik:", { email, code, uid });
      return null;
    }

    // Zaten doğrulanmışsa gönderme
    if (data.verified === true) {
      console.log("Zaten doğrulanmış, email gönderilmiyor.");
      return null;
    }

    console.log(`Doğrulama kodu gönderiliyor: ${email} (uid: ${uid})`);

    // SMTP Transport oluştur
    const transporter = nodemailer.createTransport({
      host: smtpHost.value(),
      port: parseInt(smtpPort.value()),
      secure: false, // TLS kullan
      auth: {
        user: smtpUser.value(),
        pass: smtpPass.value(),
      },
    });

    // Email içeriği
    const mailOptions = {
      from: smtpFrom.value(),
      to: email,
      subject: "Peti - Email Doğrulama Kodunuz",
      html: `
        <!DOCTYPE html>
        <html>
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1.0">
        </head>
        <body style="margin: 0; padding: 0; background-color: #f5f5f5; font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;">
          <table role="presentation" cellpadding="0" cellspacing="0" width="100%" style="background-color: #f5f5f5;">
            <tr>
              <td align="center" style="padding: 40px 20px;">
                <table role="presentation" cellpadding="0" cellspacing="0" width="480" style="background-color: #ffffff; border-radius: 16px; overflow: hidden; box-shadow: 0 4px 24px rgba(0,0,0,0.08);">
                  
                  <!-- Header -->
                  <tr>
                    <td style="background: linear-gradient(135deg, #7C3AED, #EC4899); padding: 32px 40px; text-align: center;">
                      <h1 style="color: #ffffff; margin: 0; font-size: 28px; font-weight: 700;">🐾 Peti</h1>
                      <p style="color: rgba(255,255,255,0.9); margin: 8px 0 0; font-size: 14px;">Email Doğrulama</p>
                    </td>
                  </tr>
                  
                  <!-- Body -->
                  <tr>
                    <td style="padding: 40px;">
                      <p style="color: #333; font-size: 16px; margin: 0 0 16px; line-height: 1.5;">
                        Merhaba! 👋
                      </p>
                      <p style="color: #555; font-size: 14px; margin: 0 0 32px; line-height: 1.6;">
                        Peti hesabını doğrulamak için aşağıdaki kodu uygulamaya gir:
                      </p>
                      
                      <!-- Code Box -->
                      <div style="background: linear-gradient(135deg, #f8f4ff, #fdf2f8); border: 2px solid #e9d5ff; border-radius: 12px; padding: 24px; text-align: center; margin: 0 0 32px;">
                        <p style="color: #7C3AED; font-size: 36px; font-weight: 800; letter-spacing: 12px; margin: 0; font-family: 'Courier New', monospace;">
                          ${code}
                        </p>
                      </div>
                      
                      <p style="color: #888; font-size: 13px; margin: 0 0 8px; line-height: 1.5;">
                        ⏱️ Bu kod <strong>3 dakika</strong> içinde geçerliliğini yitirecektir.
                      </p>
                      <p style="color: #888; font-size: 13px; margin: 0; line-height: 1.5;">
                        Eğer bu işlemi siz yapmadıysanız, bu emaili görmezden gelebilirsiniz.
                      </p>
                    </td>
                  </tr>
                  
                  <!-- Footer -->
                  <tr>
                    <td style="background-color: #fafafa; padding: 20px 40px; text-align: center; border-top: 1px solid #f0f0f0;">
                      <p style="color: #aaa; font-size: 12px; margin: 0;">
                        © ${new Date().getFullYear()} Peti App. Tüm hakları saklıdır.
                      </p>
                    </td>
                  </tr>
                  
                </table>
              </td>
            </tr>
          </table>
        </body>
        </html>
      `,
      text: `Peti Doğrulama Kodunuz: ${code}\n\nBu kod 3 dakika içinde geçerliliğini yitirecektir.\nEğer bu işlemi siz yapmadıysanız, bu emaili görmezden gelebilirsiniz.`,
    };

    try {
      const info = await transporter.sendMail(mailOptions);
      console.log("Email başarıyla gönderildi:", info.messageId);

      // Firestore'da email gönderildi olarak işaretle
      await snapshot.ref.update({
        emailSent: true,
        emailSentAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      return { success: true, messageId: info.messageId };
    } catch (error) {
      console.error("Email gönderme hatası:", error);

      // Hatayı Firestore'a kaydet
      await snapshot.ref.update({
        emailSent: false,
        emailError: error.message,
      });

      return { success: false, error: error.message };
    }
  }
);

// ========================================
// Görsel İçerik Denetimi (Content Moderation)
// ========================================

const { onObjectFinalized } = require("firebase-functions/v2/storage");
const vision = require("@google-cloud/vision");

const visionClient = new vision.ImageAnnotatorClient();

/**
 * Firebase Storage'a yüklenen görselleri Google Cloud Vision SafeSearch ile denetler.
 * community/pending/{channelId}/{postId}/image.jpg yolundaki dosyaları dinler.
 * 
 * Güvenli → community/approved/ klasörüne taşır, Firestore'da imageUrl ve imageStatus günceller
 * Uygunsuz → Dosyayı siler, Firestore'da imageStatus = 'rejected' yapar
 */
exports.moderateImage = onObjectFinalized(
  {
    region: "europe-west1",
    // Sadece community/pending/ altındaki dosyaları filtrele
  },
  async (event) => {
    const object = event.data;
    const filePath = object.name;
    const contentType = object.contentType;

    // Sadece community/pending/ veya profile_pictures/pending/ altındaki görselleri işle
    const isCommunityImage = filePath && filePath.startsWith("community/pending/");
    const isProfileImage = filePath && filePath.startsWith("profile_pictures/pending/");

    if (!isCommunityImage && !isProfileImage) {
      console.log("Atlaniyor: pending disinda:", filePath);
      return null;
    }

    // Sadece görsel dosyaları işle
    if (!contentType || !contentType.startsWith("image/")) {
      console.log("Atlaniyor: gorsel degil:", contentType);
      return null;
    }

    console.log(`Gorsel denetimi basliyor: ${filePath}`);

    // ── Profile Picture Moderation ──
    if (isProfileImage) {
      // Path: profile_pictures/pending/{uid}/photo.jpg
      const pathParts = filePath.split("/");
      const uid = pathParts[2];

      const bucket = admin.storage().bucket(object.bucket);
      const file = bucket.file(filePath);
      const db = admin.firestore();

      try {
        const [result] = await visionClient.safeSearchDetection(
          `gs://${object.bucket}/${filePath}`
        );
        const safeSearch = result.safeSearchAnnotation;
        console.log("Profil foto SafeSearch:", JSON.stringify(safeSearch));

        const dangerLevels = ["VERY_LIKELY", "LIKELY"];
        const isUnsafe =
          dangerLevels.includes(safeSearch.adult) ||
          dangerLevels.includes(safeSearch.violence) ||
          dangerLevels.includes(safeSearch.racy);

        if (isUnsafe) {
          console.log(`PROFIL REDDEDILDI: uid=${uid}`);
          await file.delete();

          // Write moderation result for client polling
          await db.collection("profile_photo_moderation").doc(uid).set({
            status: "rejected",
            reason: { adult: safeSearch.adult, violence: safeSearch.violence, racy: safeSearch.racy },
            checkedAt: admin.firestore.FieldValue.serverTimestamp(),
          });

          return { result: "rejected" };
        } else {
          // ✅ Safe — move to approved path
          const approvedPath = `profile_pictures/${uid}/photo.jpg`;
          const approvedFile = bucket.file(approvedPath);

          await file.copy(approvedFile);
          await approvedFile.makePublic();
          const publicUrl = `https://storage.googleapis.com/${object.bucket}/${approvedPath}?v=${Date.now()}`;
          await file.delete();

          // Update user profile
          await db.collection("users").doc(uid).update({
            photoUrl: publicUrl,
          });

          // Write moderation result for client polling
          await db.collection("profile_photo_moderation").doc(uid).set({
            status: "approved",
            photoUrl: publicUrl,
            checkedAt: admin.firestore.FieldValue.serverTimestamp(),
          });

          console.log(`PROFIL ONAYLANDI: uid=${uid} -> ${publicUrl}`);
          return { result: "approved", url: publicUrl };
        }
      } catch (error) {
        console.error("Profil foto denetim hatasi:", error);
        await db.collection("profile_photo_moderation").doc(uid).set({
          status: "error",
          error: error.message,
          checkedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        return { result: "error", error: error.message };
      }
    }

    // ── Community Image Moderation ──

    // Detect comment images: community/pending/{channelId}/{postId}/comments/{commentId}/image.jpg
    const pathParts = filePath.split("/");
    const isCommentImage = pathParts.length >= 7 && pathParts[4] === "comments";

    if (isCommentImage) {
      // Path: community/pending/{channelId}/{postId}/comments/{commentId}/image.jpg
      const channelId = pathParts[2];
      const postId = pathParts[3];
      const commentId = pathParts[5];

      const bucket = admin.storage().bucket(object.bucket);
      const file = bucket.file(filePath);
      const db = admin.firestore();

      const commentRef = db
        .collection("forum_channels")
        .doc(channelId)
        .collection("posts")
        .doc(postId)
        .collection("comments")
        .doc(commentId);

      try {
        const [result] = await visionClient.safeSearchDetection(
          `gs://${object.bucket}/${filePath}`
        );
        const safeSearch = result.safeSearchAnnotation;
        console.log("Yorum gorseli SafeSearch:", JSON.stringify(safeSearch));

        const dangerLevels = ["VERY_LIKELY", "LIKELY"];
        const isUnsafe =
          dangerLevels.includes(safeSearch.adult) ||
          dangerLevels.includes(safeSearch.violence) ||
          dangerLevels.includes(safeSearch.racy);

        if (isUnsafe) {
          console.log(`YORUM GORSELI REDDEDILDI: ${filePath}`);

          // 1. Görseli sil
          await file.delete();

          // 2. Yorum bilgilerini al ve yorumu sil
          const commentSnapshot = await commentRef.get();
          const userId = commentSnapshot.exists ? commentSnapshot.data().userId : null;
          await commentRef.delete();

          // 3. Yorum sayısını azalt
          const postRef = db
            .collection("forum_channels")
            .doc(channelId)
            .collection("posts")
            .doc(postId);
          await postRef.update({ commentCount: admin.firestore.FieldValue.increment(-1) });

          // 4. Kullanıcı ihlal kaydı ve ceza sistemi
          if (userId) {
            const modRef = db.collection("user_moderation").doc(userId);
            await db.runTransaction(async (transaction) => {
              const modDoc = await transaction.get(modRef);
              const modData = modDoc.exists ? modDoc.data() : {};
              const currentViolations = (modData.violationCount || 0) + 1;
              const banCount = modData.banCount || 0;
              const updateData = {
                violationCount: currentViolations,
                lastViolationAt: admin.firestore.FieldValue.serverTimestamp(),
              };
              if (currentViolations >= 3) {
                const banDays = Math.pow(2, banCount);
                const banUntil = new Date();
                banUntil.setDate(banUntil.getDate() + banDays);
                updateData.bannedUntil = admin.firestore.Timestamp.fromDate(banUntil);
                updateData.banCount = banCount + 1;
                updateData.violationCount = 0;
                updateData.lastBanDays = banDays;
              }
              updateData.violationHistory = admin.firestore.FieldValue.arrayUnion({
                channelId, postId, commentId,
                reason: { adult: safeSearch.adult, violence: safeSearch.violence, racy: safeSearch.racy },
                timestamp: new Date().toISOString(),
                type: "comment_image",
              });
              transaction.set(modRef, updateData, { merge: true });
            });
          }

          // 5. Kullanıcıya bildirim
          if (userId) {
            await db.collection("user_notifications").doc(userId)
              .collection("items").add({
                type: "image_rejected",
                title: "Yorum",
                message: "Yorum fotoğrafınız topluluk kurallarına aykırı bulundu ve yorumunuz silindi.",
                read: false,
                createdAt: admin.firestore.FieldValue.serverTimestamp(),
              });
          }

          return { result: "rejected", commentDeleted: true };
        } else {
          // ✅ Güvenli — approved klasörüne taşı
          const approvedPath = filePath.replace("pending/", "approved/");
          const approvedFile = bucket.file(approvedPath);

          await file.copy(approvedFile);
          await approvedFile.makePublic();
          const publicUrl = `https://storage.googleapis.com/${object.bucket}/${approvedPath}`;
          await file.delete();

          // Yorumu güncelle
          await commentRef.update({
            imageStatus: "approved",
            imageUrl: publicUrl,
          });

          console.log(`YORUM GORSELI ONAYLANDI: ${filePath} -> ${approvedPath}`);
          return { result: "approved", url: publicUrl };
        }
      } catch (error) {
        console.error("Yorum gorseli denetim hatasi:", error);
        try {
          await commentRef.update({
            imageStatus: "error",
            moderationError: error.message,
          });
        } catch (updateError) {
          console.error("Yorum Firestore guncelleme hatasi:", updateError);
        }
        return { result: "error", error: error.message };
      }
    }

    // ── Community Post Image Moderation ──

    // Path: community/pending/{channelId}/{postId}/image.jpg
    if (pathParts.length < 5) {
      console.log("Gecersiz path yapisi:", filePath);
      return null;
    }

    const channelId = pathParts[2];
    const postId = pathParts[3];

    const bucket = admin.storage().bucket(object.bucket);
    const file = bucket.file(filePath);

    try {
      // Google Cloud Vision SafeSearch analizi
      const [result] = await visionClient.safeSearchDetection(
        `gs://${object.bucket}/${filePath}`
      );

      const safeSearch = result.safeSearchAnnotation;
      console.log("SafeSearch sonuclari:", JSON.stringify(safeSearch));

      // Uygunsuz içerik kontrolü
      const dangerLevels = ["VERY_LIKELY", "LIKELY"];
      const isUnsafe =
        dangerLevels.includes(safeSearch.adult) ||
        dangerLevels.includes(safeSearch.violence) ||
        dangerLevels.includes(safeSearch.racy);

      const db = admin.firestore();
      const postRef = db
        .collection("forum_channels")
        .doc(channelId)
        .collection("posts")
        .doc(postId);

      if (isUnsafe) {
        // ❌ Uygunsuz içerik — görseli ve gönderiyi tamamen sil
        console.log(`REDDEDILDI: ${filePath} (adult=${safeSearch.adult}, violence=${safeSearch.violence}, racy=${safeSearch.racy})`);

        // 1. Görseli sil
        await file.delete();

        // 2. Gönderi bilgilerini al (userId için) ve gönderiyi sil
        const postSnapshot = await postRef.get();
        const userId = postSnapshot.exists ? postSnapshot.data().userId : null;

        await postRef.delete();

        // 3. Kullanıcı ihlal kaydı ve ceza sistemi
        if (userId) {
          const modRef = db.collection("user_moderation").doc(userId);

          await db.runTransaction(async (transaction) => {
            const modDoc = await transaction.get(modRef);
            const modData = modDoc.exists ? modDoc.data() : {};

            const currentViolations = (modData.violationCount || 0) + 1;
            const banCount = modData.banCount || 0;

            const updateData = {
              violationCount: currentViolations,
              lastViolationAt: admin.firestore.FieldValue.serverTimestamp(),
            };

            // Her 3 ihlalde bir ceza uygula
            if (currentViolations >= 3) {
              // Ceza süresi: 1 gün × 2^banCount (1 gün, 2 gün, 4 gün, 8 gün...)
              const banDays = Math.pow(2, banCount);
              const banUntil = new Date();
              banUntil.setDate(banUntil.getDate() + banDays);

              updateData.bannedUntil = admin.firestore.Timestamp.fromDate(banUntil);
              updateData.banCount = banCount + 1;
              updateData.violationCount = 0; // İhlal sayacını sıfırla
              updateData.lastBanDays = banDays;

              console.log(`BAN UYGULANDI: userId=${userId}, sure=${banDays} gun, toplamBan=${banCount + 1}`);
            }

            // İhlal geçmişine ekle
            updateData.violationHistory = admin.firestore.FieldValue.arrayUnion({
              channelId,
              postId,
              reason: { adult: safeSearch.adult, violence: safeSearch.violence, racy: safeSearch.racy },
              timestamp: new Date().toISOString(),
            });

            transaction.set(modRef, updateData, { merge: true });
          });
        }

        // 4. Kullanıcıya bildirim gönder
        if (userId) {
          await db.collection("user_notifications").doc(userId)
            .collection("items").add({
              type: "image_rejected",
              title: postSnapshot.exists ? (postSnapshot.data().title || "Gönderi") : "Gönderi",
              message: "Fotoğrafınız topluluk kurallarına aykırı bulundu ve gönderiniz silindi.",
              read: false,
              createdAt: admin.firestore.FieldValue.serverTimestamp(),
            });
        }

        return { result: "rejected", postDeleted: true };
      } else {
        // ✅ Güvenli içerik — approved klasörüne taşı
        const approvedPath = filePath.replace("pending/", "approved/");
        const approvedFile = bucket.file(approvedPath);

        console.log(`ONAYLANDI: ${filePath} -> ${approvedPath}`);

        // Dosyayı kopyala
        await file.copy(approvedFile);

        // Approved dosyanın public URL'ini al
        await approvedFile.makePublic();
        const publicUrl = `https://storage.googleapis.com/${object.bucket}/${approvedPath}`;

        // Orijinal (pending) dosyayı sil
        await file.delete();

        // Firestore'u güncelle
        await postRef.update({
          imageStatus: "approved",
          imageUrl: publicUrl,
          moderationDetails: {
            adult: safeSearch.adult,
            violence: safeSearch.violence,
            racy: safeSearch.racy,
            checkedAt: admin.firestore.FieldValue.serverTimestamp(),
          },
        });

        // Kullanıcıya bildirim gönder
        const postSnap = await postRef.get();
        const postUserId = postSnap.exists ? postSnap.data().userId : null;
        if (postUserId) {
          await db.collection("user_notifications").doc(postUserId)
            .collection("items").add({
              type: "image_approved",
              title: postSnap.data().title || "Gönderi",
              message: "Fotoğrafınız onaylandı ve gönderiniz yayında!",
              read: false,
              createdAt: admin.firestore.FieldValue.serverTimestamp(),
            });
        }

        return { result: "approved", url: publicUrl };
      }
    } catch (error) {
      console.error("Gorsel denetim hatasi:", error);

      // Hata durumunda postu pending olarak bırak
      const db = admin.firestore();
      try {
        await db
          .collection("forum_channels")
          .doc(channelId)
          .collection("posts")
          .doc(postId)
          .update({
            imageStatus: "error",
            moderationError: error.message,
          });
      } catch (updateError) {
        console.error("Firestore guncelleme hatasi:", updateError);
      }

      return { result: "error", error: error.message };
    }
  }
);

// ========================================
// Haftalık Gönderi Migrasyonu (Weekly Post Migration)
// ========================================

/**
 * Her Pazartesi 00:05'te (Europe/Istanbul) çalışır.
 * weekly_active kanalındaki tüm gönderileri weekly_archive'e taşır.
 * weekTag alanı korunur — arşivde hangi haftaya ait olduğu görünür.
 */
exports.migrateWeeklyPosts = onSchedule(
  {
    schedule: "5 0 * * 1", // Her Pazartesi 00:05
    timeZone: "Europe/Istanbul",
    region: "europe-west1",
  },
  async (event) => {
    const db = admin.firestore();
    const activeRef = db.collection("forum_channels").doc("weekly_active").collection("posts");
    const archiveRef = db.collection("forum_channels").doc("weekly_archive").collection("posts");

    const snapshot = await activeRef.get();

    if (snapshot.empty) {
      console.log("weekly_active kanalında gönderi yok, migrasyon atlanıyor.");
      return null;
    }

    console.log(`${snapshot.size} gönderi weekly_archive'e taşınıyor...`);

    let batch = db.batch();
    let count = 0;

    for (const doc of snapshot.docs) {
      const data = doc.data();

      // Arşive kopyala (aynı doc ID ile)
      const archiveDoc = archiveRef.doc(doc.id);
      batch.set(archiveDoc, {
        ...data,
        migratedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      // Orijinali sil
      batch.delete(doc.ref);
      count++;

      // Firestore batch limiti 500 — her 200 işlemde commit et
      // (her gönderi 2 işlem: set + delete, yani 200 gönderi = 400 işlem)
      if (count % 200 === 0) {
        await batch.commit();
        batch = db.batch(); // Yeni batch oluştur
        console.log(`${count} gönderi taşındı (batch commit)...`);
      }
    }

    // Kalan batch'i commit et
    if (count % 200 !== 0) {
      await batch.commit();
    }

    console.log(`Migrasyon tamamlandı: ${count} gönderi weekly_archive'e taşındı.`);
    return { migrated: count };
  }
);

// ========================================
// Hesap Silme (Account Deletion)
// ========================================

const { onCall, HttpsError } = require("firebase-functions/v2/https");

exports.deleteUserAccount = onCall(
  { region: "europe-west1", enforceAppCheck: false },
  async (request) => {
    const uid = request.auth?.uid;
    if (!uid) {
      throw new HttpsError("unauthenticated", "Kimlik doğrulaması gerekli.");
    }

    const db = admin.firestore();
    const bucket = admin.storage().bucket();

    console.log(`Hesap silme başlatıldı: uid=${uid}`);

    try {
      // 1. Kullanıcı bilgilerini al (username için)
      const userDoc = await db.collection("users").doc(uid).get();
      const userData = userDoc.exists ? userDoc.data() : {};
      const username = userData.username;

      // 2. Community gönderilerini anonimleştir (silme yok, sadece isim değiştir)
      const channelsSnap = await db.collection("forum_channels").get();
      for (const channelDoc of channelsSnap.docs) {
        // Update posts
        const postsSnap = await channelDoc.ref
          .collection("posts")
          .where("userId", "==", uid)
          .get();

        let batch = db.batch();
        let batchCount = 0;

        for (const postDoc of postsSnap.docs) {
          batch.update(postDoc.ref, {
            userId: "deleted_user",
            authorName: "Silinmiş Hesap",
            userPhotoUrl: null,
            petName: null,
            petImageUrl: null,
          });
          batchCount++;

          if (batchCount >= 400) {
            await batch.commit();
            batch = db.batch();
            batchCount = 0;
          }
        }
        if (batchCount > 0) await batch.commit();

        // Update comments for this user across all posts in this channel
        // Wait, Firestore collection Group query is better for finding all comments by this user
      }

      // Update comments globally via collection group
      const commentsSnap = await db.collectionGroup("comments")
        .where("userId", "==", uid)
        .get();

      let commentBatch = db.batch();
      let commentBatchCount = 0;

      for (const commentDoc of commentsSnap.docs) {
        commentBatch.update(commentDoc.ref, {
          userId: "deleted_user",
          authorName: "Silinmiş Hesap",
          userPhotoUrl: null,
          petName: null,
          petImageUrl: null,
        });
        commentBatchCount++;

        if (commentBatchCount >= 400) {
          await commentBatch.commit();
          commentBatch = db.batch();
          commentBatchCount = 0;
        }
      }
      if (commentBatchCount > 0) await commentBatch.commit();

      // Update replyToAuthorName in comments that replied to this user
      if (username) {
        // This is a best effort since replyToAuthorName is stored as a display name
        const repliesSnap = await db.collectionGroup("comments")
          .where("replyToAuthorName", "==", username)
          .get();

        let replyBatch = db.batch();
        let replyBatchCount = 0;

        for (const replyDoc of repliesSnap.docs) {
          replyBatch.update(replyDoc.ref, {
            replyToAuthorName: "Silinmiş Hesap",
          });
          replyBatchCount++;

          if (replyBatchCount >= 400) {
            await replyBatch.commit();
            replyBatch = db.batch();
            replyBatchCount = 0;
          }
        }
        if (replyBatchCount > 0) await replyBatch.commit();
      }

      console.log("Gönderiler ve yorumlar anonimleştirildi.");

      // 3. Alt koleksiyonları sil
      const subCollections = [
        "pets", "saved_posts", "health_events",
      ];
      for (const subCol of subCollections) {
        const snap = await db.collection("users").doc(uid).collection(subCol).get();
        let batch = db.batch();
        let count = 0;
        for (const doc of snap.docs) {
          batch.delete(doc.ref);
          count++;
          if (count >= 400) {
            await batch.commit();
            batch = db.batch();
            count = 0;
          }
        }
        if (count > 0) await batch.commit();
      }

      // Game sub-collections
      const gameSubCols = ["owned_cosmetics", "daily_tasks"];
      for (const subCol of gameSubCols) {
        const snap = await db.collection("users").doc(uid).collection("game").doc(subCol).collection(subCol).get();
        // Also try direct path
        const directSnap = await db.collection(`users/${uid}/game/${subCol}`).get().catch(() => ({ docs: [] }));
        const allDocs = [...snap.docs, ...directSnap.docs];
        let batch = db.batch();
        let count = 0;
        for (const doc of allDocs) {
          batch.delete(doc.ref);
          count++;
          if (count >= 400) {
            await batch.commit();
            batch = db.batch();
            count = 0;
          }
        }
        if (count > 0) await batch.commit();
      }

      // Delete game wallet doc
      await db.collection("users").doc(uid).collection("game").doc("wallet").delete().catch(() => { });

      console.log("Alt koleksiyonlar silindi.");

      // 4. Takip ilişkilerini sil
      const followsAsFollower = await db.collection("follows").where("followerId", "==", uid).get();
      const followsAsFollowed = await db.collection("follows").where("followedId", "==", uid).get();
      let followBatch = db.batch();
      let followCount = 0;
      for (const doc of [...followsAsFollower.docs, ...followsAsFollowed.docs]) {
        followBatch.delete(doc.ref);
        followCount++;
        if (followCount >= 400) {
          await followBatch.commit();
          followBatch = db.batch();
          followCount = 0;
        }
      }
      if (followCount > 0) await followBatch.commit();
      console.log("Takip ilişkileri silindi.");

      // 5. Kullanıcı adı rezervasyonunu sil
      if (username) {
        await db.collection("usernames").doc(username).delete().catch(() => { });
      }

      // 6. Diğer koleksiyonları sil
      await db.collection("verification_codes").doc(uid).delete().catch(() => { });
      await db.collection("user_moderation").doc(uid).delete().catch(() => { });
      await db.collection("profile_photo_moderation").doc(uid).delete().catch(() => { });

      // Bildirimler
      const notifSnap = await db.collection("user_notifications").doc(uid).collection("items").get();
      let notifBatch = db.batch();
      let notifCount = 0;
      for (const doc of notifSnap.docs) {
        notifBatch.delete(doc.ref);
        notifCount++;
        if (notifCount >= 400) {
          await notifBatch.commit();
          notifBatch = db.batch();
          notifCount = 0;
        }
      }
      if (notifCount > 0) await notifBatch.commit();

      // 7. Profil fotoğraflarını Storage'dan sil
      try {
        const [files] = await bucket.getFiles({ prefix: `profile_pictures/${uid}/` });
        for (const file of files) {
          await file.delete().catch(() => { });
        }
        const [pendingFiles] = await bucket.getFiles({ prefix: `profile_pictures/pending/${uid}/` });
        for (const file of pendingFiles) {
          await file.delete().catch(() => { });
        }
      } catch (e) {
        console.warn("Storage temizleme hatası:", e.message);
      }

      // 8. Ana kullanıcı dokümanını sil
      await db.collection("users").doc(uid).delete();
      console.log("Kullanıcı dokümanı silindi.");

      // 9. Firebase Auth hesabını sil
      await admin.auth().deleteUser(uid);
      console.log(`Hesap tamamen silindi: uid=${uid}`);

      return { success: true };
    } catch (error) {
      console.error("Hesap silme hatası:", error);
      throw new HttpsError("internal", "Hesap silinirken bir hata oluştu: " + error.message);
    }
  }
);

// ========================================
// Admin Panel — Cloud Functions
// ========================================

/**
 * Yardımcı: Admin yetkisi kontrolü (Custom Claims)
 */
function requireAdmin(request) {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Kimlik doğrulaması gerekli.");
  }
  if (!request.auth.token.admin) {
    throw new HttpsError("permission-denied", "Admin yetkisi gerekli.");
  }
}

/**
 * Admin log kaydı oluşturur
 */
async function createAdminLog(adminUid, action, details) {
  const db = admin.firestore();
  await db.collection("admin_logs").add({
    adminUid,
    action,
    details,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });
}

/**
 * Kullanıcıya admin yetkisi ver/kaldır
 * Sadece mevcut adminler çağırabilir.
 */
exports.setAdminRole = onCall(
  { region: "europe-west1" },
  async (request) => {
    requireAdmin(request);

    const { targetUid, isAdmin: grantAdmin } = request.data;
    if (!targetUid) {
      throw new HttpsError("invalid-argument", "targetUid gerekli.");
    }

    const db = admin.firestore();

    // Hedef kullanıcının var olduğunu doğrula
    const userDoc = await db.collection("users").doc(targetUid).get();
    if (!userDoc.exists) {
      throw new HttpsError("not-found", "Kullanıcı bulunamadı.");
    }

    // Custom Claims güncelle
    await admin.auth().setCustomUserClaims(targetUid, { admin: !!grantAdmin });

    // Firestore'daki isAdmin field'ını senkronize et
    await db.collection("users").doc(targetUid).update({ isAdmin: !!grantAdmin });

    await createAdminLog(request.auth.uid, "set_admin_role", {
      targetUid,
      isAdmin: !!grantAdmin,
    });

    console.log(`Admin rolü güncellendi: uid=${targetUid}, isAdmin=${!!grantAdmin}`);
    return { success: true };
  }
);

/**
 * Report (Şikayet) işleme — Admin yalnızca
 * action: 'delete' | 'ban' | 'warn' | 'dismiss'
 */
exports.handleReport = onCall(
  { region: "europe-west1" },
  async (request) => {
    requireAdmin(request);

    const { reportId, action, adminNote, banDays } = request.data;
    if (!reportId || !action) {
      throw new HttpsError("invalid-argument", "reportId ve action gerekli.");
    }

    const db = admin.firestore();
    const reportRef = db.collection("reports").doc(reportId);
    const reportSnap = await reportRef.get();

    if (!reportSnap.exists) {
      throw new HttpsError("not-found", "Report bulunamadı.");
    }

    const report = reportSnap.data();

    // Report'u güncelle
    await reportRef.update({
      status: action === "dismiss" ? "dismissed" : "resolved",
      reviewedAt: admin.firestore.FieldValue.serverTimestamp(),
      reviewedBy: request.auth.uid,
      adminNote: adminNote || null,
      action,
    });

    // Aksiyona göre işlem yap
    if (action === "delete" && report.contentId) {
      // İçeriği sil
      if (report.contentType === "post" && report.channelId) {
        await db
          .collection("forum_channels")
          .doc(report.channelId)
          .collection("posts")
          .doc(report.contentId)
          .delete();
      } else if (report.contentType === "comment" && report.channelId && report.postId) {
        await db
          .collection("forum_channels")
          .doc(report.channelId)
          .collection("posts")
          .doc(report.postId)
          .collection("comments")
          .doc(report.contentId)
          .delete();
      }

      // Bildirilen kullanıcıya bildirim
      if (report.reportedUserId) {
        await db
          .collection("user_notifications")
          .doc(report.reportedUserId)
          .collection("items")
          .add({
            type: "content_removed",
            title: "İçerik Kaldırıldı",
            message: "Paylaşımınız topluluk kurallarına aykırı bulunduğu için kaldırıldı.",
            read: false,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
          });
      }
    }

    if (action === "ban" && report.reportedUserId) {
      const days = banDays || 7;
      const banUntil = new Date();
      banUntil.setDate(banUntil.getDate() + days);

      const modRef = db.collection("user_moderation").doc(report.reportedUserId);
      await modRef.set(
        {
          bannedUntil: admin.firestore.Timestamp.fromDate(banUntil),
          banCount: admin.firestore.FieldValue.increment(1),
          lastBanDays: days,
          lastBanReason: adminNote || "Admin tarafından banlandı",
        },
        { merge: true }
      );

      await db
        .collection("user_notifications")
        .doc(report.reportedUserId)
        .collection("items")
        .add({
          type: "user_banned",
          title: "Hesap Kısıtlaması",
          message: `Topluluk kurallarına aykırı davranış nedeniyle hesabınız ${days} gün süreyle kısıtlanmıştır.`,
          read: false,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
        });
    }

    if (action === "warn" && report.reportedUserId) {
      await db
        .collection("user_notifications")
        .doc(report.reportedUserId)
        .collection("items")
        .add({
          type: "admin_warning",
          title: "Uyarı",
          message: adminNote || "Paylaşımınız topluluk kurallarına aykırı bulunmuştur. Lütfen kurallara uyun.",
          read: false,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
        });
    }

    await createAdminLog(request.auth.uid, "handle_report", {
      reportId,
      action,
      reportedUserId: report.reportedUserId,
      contentType: report.contentType,
    });

    return { success: true };
  }
);

/**
 * Admin içerik silme (report olmadan direkt silme)
 */
exports.adminDeleteContent = onCall(
  { region: "europe-west1" },
  async (request) => {
    requireAdmin(request);

    const { contentType, contentId, channelId, postId, reason } = request.data;
    if (!contentType || !contentId) {
      throw new HttpsError("invalid-argument", "contentType ve contentId gerekli.");
    }

    const db = admin.firestore();

    if (contentType === "post" && channelId) {
      const postRef = db.collection("forum_channels").doc(channelId).collection("posts").doc(contentId);
      const postSnap = await postRef.get();
      const userId = postSnap.exists ? postSnap.data().userId : null;

      await postRef.delete();

      if (userId && userId !== "deleted_user") {
        await db.collection("user_notifications").doc(userId).collection("items").add({
          type: "content_removed",
          title: "İçerik Kaldırıldı",
          message: reason || "Gönderiniz admin tarafından kaldırıldı.",
          read: false,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
        });
      }
    } else if (contentType === "comment" && channelId && postId) {
      const commentRef = db
        .collection("forum_channels")
        .doc(channelId)
        .collection("posts")
        .doc(postId)
        .collection("comments")
        .doc(contentId);
      const commentSnap = await commentRef.get();
      const userId = commentSnap.exists ? commentSnap.data().userId : null;

      await commentRef.delete();

      // Yorum sayacını azalt
      await db
        .collection("forum_channels")
        .doc(channelId)
        .collection("posts")
        .doc(postId)
        .update({
          commentCount: admin.firestore.FieldValue.increment(-1),
        });

      if (userId && userId !== "deleted_user") {
        await db.collection("user_notifications").doc(userId).collection("items").add({
          type: "content_removed",
          title: "Yorum Kaldırıldı",
          message: reason || "Yorumunuz admin tarafından kaldırıldı.",
          read: false,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
        });
      }
    }

    await createAdminLog(request.auth.uid, "delete_content", {
      contentType,
      contentId,
      channelId,
      reason,
    });

    return { success: true };
  }
);

/**
 * Admin kullanıcı banlama / ban kaldırma
 */
exports.adminBanUser = onCall(
  { region: "europe-west1" },
  async (request) => {
    requireAdmin(request);

    const { targetUid, ban, banDays, reason } = request.data;
    if (!targetUid) {
      throw new HttpsError("invalid-argument", "targetUid gerekli.");
    }

    const db = admin.firestore();
    const modRef = db.collection("user_moderation").doc(targetUid);

    if (ban) {
      const days = banDays || 7;
      const banUntil = new Date();
      banUntil.setDate(banUntil.getDate() + days);

      await modRef.set(
        {
          bannedUntil: admin.firestore.Timestamp.fromDate(banUntil),
          banCount: admin.firestore.FieldValue.increment(1),
          lastBanDays: days,
          lastBanReason: reason || "Admin tarafından banlandı",
        },
        { merge: true }
      );

      await db.collection("user_notifications").doc(targetUid).collection("items").add({
        type: "user_banned",
        title: "Hesap Kısıtlaması",
        message: `Hesabınız ${days} gün süreyle kısıtlanmıştır. Sebep: ${reason || "Topluluk kurallarına aykırı davranış."}`,
        read: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    } else {
      // Ban kaldır
      await modRef.set(
        {
          bannedUntil: null,
          lastBanReason: "Ban kaldırıldı",
        },
        { merge: true }
      );

      await db.collection("user_notifications").doc(targetUid).collection("items").add({
        type: "ban_lifted",
        title: "Kısıtlama Kaldırıldı",
        message: "Hesap kısıtlamanız kaldırılmıştır.",
        read: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }

    await createAdminLog(request.auth.uid, ban ? "ban_user" : "unban_user", {
      targetUid,
      banDays: ban ? (banDays || 7) : 0,
      reason,
    });

    return { success: true };
  }
);

/**
 * Admin uyarı gönderme
 */
exports.adminWarnUser = onCall(
  { region: "europe-west1" },
  async (request) => {
    requireAdmin(request);

    const { targetUid, message } = request.data;
    if (!targetUid || !message) {
      throw new HttpsError("invalid-argument", "targetUid ve message gerekli.");
    }

    const db = admin.firestore();

    await db.collection("user_notifications").doc(targetUid).collection("items").add({
      type: "admin_warning",
      title: "Admin Uyarısı",
      message,
      read: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    await createAdminLog(request.auth.uid, "warn_user", {
      targetUid,
      message,
    });

    return { success: true };
  }
);

/**
 * Admin dashboard istatistikleri
 */
exports.getAdminStats = onCall(
  { region: "europe-west1" },
  async (request) => {
    requireAdmin(request);

    const db = admin.firestore();

    // Paralel sorgular
    const [
      usersSnap,
      pendingReportsSnap,
      allReportsSnap,
      moderationSnap,
    ] = await Promise.all([
      db.collection("users").count().get(),
      db.collection("reports").where("status", "==", "pending").count().get(),
      db.collection("reports").count().get(),
      db.collection("user_moderation").where("bannedUntil", ">", new Date()).count().get(),
    ]);

    return {
      totalUsers: usersSnap.data().count,
      pendingReports: pendingReportsSnap.data().count,
      totalReports: allReportsSnap.data().count,
      activeBans: moderationSnap.data().count,
    };
  }
);

/**
 * İlk admin kurulumu — sadece bir kez çalıştırılmalı
 * Belirtilen email'e sahip kullanıcıya admin yetkisi verir.
 * Bu fonksiyonu Firebase Console'dan veya CLI'dan çağırabilirsiniz.
 */
exports.setupInitialAdmin = onCall(
  { region: "europe-west1" },
  async (request) => {
    // Bu fonksiyon sadece henüz hiç admin yoksa çalışır
    const db = admin.firestore();
    const existingAdmins = await db
      .collection("users")
      .where("isAdmin", "==", true)
      .limit(1)
      .get();

    // Eğer zaten admin varsa, sadece mevcut adminler bu fonksiyonu kullanabilir
    if (!existingAdmins.empty) {
      if (!request.auth?.token?.admin) {
        throw new HttpsError("permission-denied", "Zaten admin mevcut. Sadece adminler bu işlemi yapabilir.");
      }
    }

    const { email } = request.data;
    if (!email) {
      throw new HttpsError("invalid-argument", "email gerekli.");
    }

    // Email ile kullanıcıyı bul
    let userRecord;
    try {
      userRecord = await admin.auth().getUserByEmail(email);
    } catch (e) {
      throw new HttpsError("not-found", "Bu email ile kayıtlı kullanıcı bulunamadı.");
    }

    // Custom Claims ayarla
    await admin.auth().setCustomUserClaims(userRecord.uid, { admin: true });

    // Firestore güncelle
    await db.collection("users").doc(userRecord.uid).update({ isAdmin: true });

    console.log(`İlk admin ayarlandı: ${email} (uid: ${userRecord.uid})`);
    return { success: true, uid: userRecord.uid };
  }
);

// ========================================
// Şifre Sıfırlama (Password Reset with Code)
// ========================================

/**
 * Şifre sıfırlama kodu gönder.
 * Unauthenticated kullanıcılar çağırabilir.
 * Rate limit: 60s cooldown, max 3 gönderim.
 */
exports.resetPasswordRequest = onCall(
  { region: "europe-west1", enforceAppCheck: false },
  async (request) => {
    const { email } = request.data;
    if (!email || typeof email !== "string") {
      throw new HttpsError("invalid-argument", "Geçerli bir e-posta adresi gerekli.");
    }

    const trimmedEmail = email.trim().toLowerCase();

    // 1. Firebase Auth'da bu email ile kullanıcı var mı kontrol et
    let userRecord;
    try {
      userRecord = await admin.auth().getUserByEmail(trimmedEmail);
    } catch (e) {
      // Güvenlik: Kullanıcı bulunamasa bile aynı mesajı döndür (email enumeration koruması)
      console.log(`Şifre sıfırlama: email bulunamadı: ${trimmedEmail}`);
      return { success: true };
    }

    const uid = userRecord.uid;
    const db = admin.firestore();
    const docRef = db.collection("password_resets").doc(uid);
    const existingDoc = await docRef.get();

    let sendCount = 0;
    let lastSentAt = null;

    if (existingDoc.exists) {
      const data = existingDoc.data();
      sendCount = data.sendCount || 0;
      const lastSentStr = data.lastSentAt;
      if (lastSentStr) {
        lastSentAt = lastSentStr.toDate ? lastSentStr.toDate() : new Date(lastSentStr);
      }
    }

    // Rate limit: max 3 gönderim
    if (sendCount >= 3) {
      throw new HttpsError("resource-exhausted", "Maksimum kod gönderim sayısına ulaştınız. Lütfen daha sonra tekrar deneyin.");
    }

    // Rate limit: 60 saniye bekleme
    if (lastSentAt) {
      const elapsed = (Date.now() - lastSentAt.getTime()) / 1000;
      if (elapsed < 60) {
        const remaining = Math.ceil(60 - elapsed);
        throw new HttpsError("resource-exhausted", `Yeni kod göndermek için ${remaining} saniye bekleyin.`);
      }
    }

    // 2. 6 haneli kod oluştur
    const code = String(100000 + Math.floor(Math.random() * 900000));

    // 3. Firestore'a kaydet
    await docRef.set({
      code,
      email: trimmedEmail,
      uid,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      lastSentAt: admin.firestore.FieldValue.serverTimestamp(),
      expiresAt: new Date(Date.now() + 3 * 60 * 1000).toISOString(), // 3 dakika
      sendCount: sendCount + 1,
      attempts: 0,
      used: false,
    });

    // 4. Email gönder
    const transporter = nodemailer.createTransport({
      host: smtpHost.value(),
      port: parseInt(smtpPort.value()),
      secure: false,
      auth: {
        user: smtpUser.value(),
        pass: smtpPass.value(),
      },
    });

    const mailOptions = {
      from: smtpFrom.value(),
      to: trimmedEmail,
      subject: "Peti - Şifre Sıfırlama Kodunuz",
      html: `
        <!DOCTYPE html>
        <html>
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1.0">
        </head>
        <body style="margin: 0; padding: 0; background-color: #f5f5f5; font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;">
          <table role="presentation" cellpadding="0" cellspacing="0" width="100%" style="background-color: #f5f5f5;">
            <tr>
              <td align="center" style="padding: 40px 20px;">
                <table role="presentation" cellpadding="0" cellspacing="0" width="480" style="background-color: #ffffff; border-radius: 16px; overflow: hidden; box-shadow: 0 4px 24px rgba(0,0,0,0.08);">
                  <tr>
                    <td style="background: linear-gradient(135deg, #f48c25, #f9a826); padding: 32px 40px; text-align: center;">
                      <h1 style="color: #ffffff; margin: 0; font-size: 28px; font-weight: 700;">🐾 Peti</h1>
                      <p style="color: rgba(255,255,255,0.9); margin: 8px 0 0; font-size: 14px;">Şifre Sıfırlama</p>
                    </td>
                  </tr>
                  <tr>
                    <td style="padding: 40px;">
                      <p style="color: #333; font-size: 16px; margin: 0 0 16px; line-height: 1.5;">
                        Merhaba! 👋
                      </p>
                      <p style="color: #555; font-size: 14px; margin: 0 0 32px; line-height: 1.6;">
                        Şifrenizi sıfırlamak için aşağıdaki kodu uygulamaya girin:
                      </p>
                      <div style="background: linear-gradient(135deg, #fff8f0, #fff3e0); border: 2px solid #ffe0b2; border-radius: 12px; padding: 24px; text-align: center; margin: 0 0 32px;">
                        <p style="color: #f48c25; font-size: 36px; font-weight: 800; letter-spacing: 12px; margin: 0; font-family: 'Courier New', monospace;">
                          ${code}
                        </p>
                      </div>
                      <p style="color: #888; font-size: 13px; margin: 0 0 8px; line-height: 1.5;">
                        ⏱️ Bu kod <strong>3 dakika</strong> içinde geçerliliğini yitirecektir.
                      </p>
                      <p style="color: #888; font-size: 13px; margin: 0; line-height: 1.5;">
                        Eğer bu işlemi siz yapmadıysanız, bu emaili görmezden gelebilirsiniz. Şifreniz değişmeyecektir.
                      </p>
                    </td>
                  </tr>
                  <tr>
                    <td style="background-color: #fafafa; padding: 20px 40px; text-align: center; border-top: 1px solid #f0f0f0;">
                      <p style="color: #aaa; font-size: 12px; margin: 0;">
                        © ${new Date().getFullYear()} Peti App. Tüm hakları saklıdır.
                      </p>
                    </td>
                  </tr>
                </table>
              </td>
            </tr>
          </table>
        </body>
        </html>
      `,
      text: `Peti Şifre Sıfırlama Kodunuz: ${code}\n\nBu kod 3 dakika içinde geçerliliğini yitirecektir.\nEğer bu işlemi siz yapmadıysanız, bu emaili görmezden gelebilirsiniz.`,
    };

    try {
      await transporter.sendMail(mailOptions);
      console.log(`Şifre sıfırlama kodu gönderildi: ${trimmedEmail}`);
    } catch (error) {
      console.error("Şifre sıfırlama email hatası:", error);
      throw new HttpsError("internal", "Email gönderilemedi. Lütfen daha sonra tekrar deneyin.");
    }

    return { success: true };
  }
);

/**
 * Şifre sıfırlama kodunu doğrula ve şifreyi güncelle.
 * Server-side: Admin SDK ile şifre güncellenir.
 * Max 5 yanlış deneme → kodu iptal et.
 */
exports.resetPasswordConfirm = onCall(
  { region: "europe-west1", enforceAppCheck: false },
  async (request) => {
    const { email, code, newPassword } = request.data;

    if (!email || !code || !newPassword) {
      throw new HttpsError("invalid-argument", "E-posta, kod ve yeni şifre gerekli.");
    }

    if (typeof newPassword !== "string" || newPassword.length < 6) {
      throw new HttpsError("invalid-argument", "Şifre en az 6 karakter olmalıdır.");
    }

    const trimmedEmail = email.trim().toLowerCase();

    // 1. E-posta ile kullanıcıyı bul
    let userRecord;
    try {
      userRecord = await admin.auth().getUserByEmail(trimmedEmail);
    } catch (e) {
      throw new HttpsError("not-found", "Geçersiz istek.");
    }

    const uid = userRecord.uid;
    const db = admin.firestore();
    const docRef = db.collection("password_resets").doc(uid);
    const doc = await docRef.get();

    if (!doc.exists) {
      throw new HttpsError("not-found", "Şifre sıfırlama talebi bulunamadı. Lütfen yeni kod talep edin.");
    }

    const data = doc.data();

    // 2. Kullanılmış mı kontrol
    if (data.used === true) {
      throw new HttpsError("failed-precondition", "Bu kod zaten kullanılmış. Lütfen yeni kod talep edin.");
    }

    // 3. Max deneme kontrolü (brute force koruması)
    const attempts = data.attempts || 0;
    if (attempts >= 5) {
      // Kodu iptal et
      await docRef.delete();
      throw new HttpsError("resource-exhausted", "Çok fazla yanlış deneme. Lütfen yeni kod talep edin.");
    }

    // 4. Süre kontrolü
    if (data.expiresAt) {
      const expiresAt = new Date(data.expiresAt);
      if (Date.now() > expiresAt.getTime()) {
        await docRef.delete();
        throw new HttpsError("deadline-exceeded", "Kodun süresi dolmuş. Lütfen yeni kod talep edin.");
      }
    }

    // 5. Kod doğrulama
    if (data.code !== code.trim()) {
      // Yanlış deneme sayısını artır
      await docRef.update({
        attempts: admin.firestore.FieldValue.increment(1),
      });
      const remaining = 4 - attempts;
      throw new HttpsError("invalid-argument", `Kod hatalı. ${remaining} deneme hakkınız kaldı.`);
    }

    // 6. Kod doğru — şifreyi güncelle (Admin SDK)
    try {
      await admin.auth().updateUser(uid, { password: newPassword });
    } catch (error) {
      console.error("Şifre güncelleme hatası:", error);
      throw new HttpsError("internal", "Şifre güncellenirken bir hata oluştu.");
    }

    // 7. Kodu kullanılmış olarak işaretle ve sil
    await docRef.delete();

    console.log(`Şifre başarıyla sıfırlandı: uid=${uid}`);
    return { success: true };
  }
);

// ========================================
// Sağlık Hatırlatıcı Push Bildirimi (Health Reminder Push Notification)
// ========================================

// pushReminderSent: false alanı Flutter tarafından doğrudan event oluşturulurken yazılır.
// onHealthEventCreated trigger'a gerek yok — checkHealthReminders cron ile kontrol ediliyor.

/**
 * STEP 2: Her dakika çalışan Cloud Scheduler.
 * Saati gelmiş ve henüz push gönderilmemiş health event'leri bulur,
 * kullanıcının FCM token'ını alır ve push notification gönderir.
 * 
 * Uygulama açık/kapalı/killed — fark etmez, push bildirim gelir.
 */
exports.checkHealthReminders = onSchedule(
  {
    schedule: "* * * * *", // Her dakika
    timeZone: "Europe/Istanbul",
    region: "europe-west1",
  },
  async (event) => {
    const db = admin.firestore();
    const now = new Date();
    const nowISO = now.toISOString();
    
    // Sadece son 1 saat içindeki eventleri işle (eski test eventlerini atla)
    const oneHourAgo = new Date(now.getTime() - 60 * 60 * 1000);
    const oneHourAgoISO = oneHourAgo.toISOString();

    console.log(`⏰ Health reminder check başladı: ${nowISO}`);
    console.log(`  Zaman penceresi: ${oneHourAgoISO} - ${nowISO}`);

    // Saati gelmiş (son 1 saat içinde), tamamlanmamış ve henüz push gönderilmemiş event'leri bul
    const eventsSnapshot = await db
      .collectionGroup("health_events")
      .where("pushReminderSent", "==", false)
      .where("isCompleted", "==", false)
      .where("date", "<=", nowISO)
      .where("date", ">=", oneHourAgoISO)
      .get();

    if (eventsSnapshot.empty) {
      console.log("Bildirim gönderilecek event yok.");
      return null;
    }

    console.log(`${eventsSnapshot.size} adet event için push gönderilecek.`);

    const promises = eventsSnapshot.docs.map(async (eventDoc) => {
      const data = eventDoc.data();
      const title = data.title || "Sağlık Hatırlatması";
      const petName = data.petName || "Evcil hayvanınız";
      const categoryLabel = data.categoryLabel || "Sağlık";
      const notes = data.notes || "Not yok";
      const userId = data.userId;

      if (!userId) {
        console.log(`userId bulunamadı, atlanıyor: ${eventDoc.id}`);
        return;
      }

      // Kullanıcının FCM token'ını al
      const userDoc = await db.collection("users").doc(userId).get();
      if (!userDoc.exists) {
        console.log(`Kullanıcı bulunamadı: uid=${userId}`);
        return;
      }

      const fcmToken = userDoc.data().fcmToken;
      if (!fcmToken) {
        console.log(`FCM token bulunamadı: uid=${userId}`);
        // Token yok ama yine de pushReminderSent olarak işaretle (tekrar denemesin)
        await eventDoc.ref.update({ pushReminderSent: true });
        return;
      }

      // Push notification mesajı
      const message = {
        token: fcmToken,
        notification: {
          title: `🐾 Hatırlatıcı: ${title}`,
          body: `Hey! Bugün ${petName} ile ${title} yapma günü! 🦴 ${categoryLabel} listendeki bu görevi tamamlamak harika hissettirecek. Notun: ${notes}`,
        },
        data: {
          eventId: eventDoc.id,
          type: "health_reminder",
          petName: petName,
          categoryLabel: categoryLabel,
        },
        android: {
          priority: "high",
          notification: {
            channelId: "health_tracker_channel",
            priority: "max",
            defaultSound: true,
            defaultVibrateTimings: true,
          },
        },
      };

      try {
        const response = await admin.messaging().send(message);
        console.log(`✅ Push gönderildi: uid=${userId}, event=${eventDoc.id}, response=${response}`);

        await eventDoc.ref.update({
          pushReminderSent: true,
          pushSentAt: admin.firestore.FieldValue.serverTimestamp(),
        });
      } catch (error) {
        console.error(`❌ Push hatası: uid=${userId}, event=${eventDoc.id}`, error.message);

        // Token geçersizse işaretle (sonsuz döngü olmasın)
        if (error.code === "messaging/registration-token-not-registered" ||
            error.code === "messaging/invalid-registration-token") {
          await eventDoc.ref.update({ pushReminderSent: true, pushError: error.message });
        }
      }
    });

    await Promise.all(promises);
    console.log("✅ Health reminder check tamamlandı.");
  }
);

