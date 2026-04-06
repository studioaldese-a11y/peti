/**
 * İlk Admin Kurulum Scripti
 * 
 * Kullanım:
 *   node setup_admin.js
 * 
 * Bu script admin@peti.app kullanıcısına Custom Claims ile admin yetkisi verir.
 * Sadece bir kez çalıştırılması yeterlidir.
 */

const admin = require("firebase-admin");

// Firebase Admin SDK'yı başlat
admin.initializeApp({
    projectId: "root-rampart-481515-u3",
});

const TARGET_EMAIL = "admin@peti.app";

async function setupAdmin() {
    try {
        // 1. Email ile kullanıcıyı bul
        console.log(`🔍 "${TARGET_EMAIL}" aranıyor...`);
        const userRecord = await admin.auth().getUserByEmail(TARGET_EMAIL);
        console.log(`✅ Kullanıcı bulundu: uid=${userRecord.uid}`);

        // 2. Custom Claims ayarla
        console.log("🔐 Custom Claims ayarlanıyor...");
        await admin.auth().setCustomUserClaims(userRecord.uid, { admin: true });
        console.log("✅ Custom Claims ayarlandı: { admin: true }");

        // 3. Firestore'daki isAdmin field'ını güncelle
        console.log("📝 Firestore güncelleniyor...");
        await admin.firestore().collection("users").doc(userRecord.uid).update({
            isAdmin: true,
        });
        console.log("✅ Firestore güncellendi: isAdmin = true");

        console.log("\n🎉 Admin kurulumu tamamlandı!");
        console.log("⚠️  Şimdi uygulamadan çıkış yapıp tekrar giriş yapın.");
        console.log("   (Custom Claims yeni token ile yansıyacaktır)\n");

        process.exit(0);
    } catch (error) {
        if (error.code === "auth/user-not-found") {
            console.error(`❌ "${TARGET_EMAIL}" ile kayıtlı kullanıcı bulunamadı.`);
            console.error("   Önce bu email ile uygulamaya kayıt olun.");
        } else {
            console.error("❌ Hata:", error.message);
        }
        process.exit(1);
    }
}

setupAdmin();
