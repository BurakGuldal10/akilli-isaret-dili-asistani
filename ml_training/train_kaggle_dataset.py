"""
KAGGLE TİD VERİ SETİ İLE MODEL EĞİTİMİ (ml_training/train_kaggle_dataset.py)
=============================================================================
Bu betik Kaggle'dan indirilen 2.974 adet TİD parmak alfabesi görselini işler,
[0, 1] normalizasyonu yapar, %80 Train / %20 Test olarak böler ve eğitilen
modeli doğrudan backend/models/model.p konumuna kaydeder.
"""

import os
import sys
import cv2
import pickle
import numpy as np
from collections import Counter
from sklearn.ensemble import RandomForestClassifier
from sklearn.model_selection import train_test_split
from sklearn.metrics import accuracy_score, classification_report
import mediapipe as mp
mp_hands = mp.solutions.hands

PROJECT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA_DIR = r"C:\Users\ASUS\.cache\kagglehub\datasets\feronial\turkish-sign-languagefinger-spelling\versions\1\tsl finger spelling\Images"
OUTPUT_MODEL_DIR = os.path.join(PROJECT_ROOT, "backend", "models")
OUTPUT_MODEL_PATH = os.path.join(OUTPUT_MODEL_DIR, "model.p")
os.makedirs(OUTPUT_MODEL_DIR, exist_ok=True)

# Görsel sembol -> Türkçe harf eşleme tablosu
SYMBOL_TO_LETTER = {
    '+': 'Ç',
    '_': 'Ğ',
    '!': 'İ',
    ',': 'Ö',
    ';': 'Ş',
    '=': 'Ü',
}

def normalize_landmarks(x_, y_):
    """Koordinatları mobil uygulama ile %100 uyumlu biçimde [0.0, 1.0] aralığına normalize eder."""
    min_x, max_x = min(x_), max(x_)
    min_y, max_y = min(y_), max(y_)
    width = (max_x - min_x) if (max_x - min_x) > 1e-6 else 1e-6
    height = (max_y - min_y) if (max_y - min_y) > 1e-6 else 1e-6
    data_aux = []
    for x, y in zip(x_, y_):
        data_aux.append((x - min_x) / width)
        data_aux.append((y - min_y) / height)
    return data_aux

def rotate_landmarks(data_aux, angle_deg):
    """Merkez (0.5, 0.5) etrafında döndürme yaparak açı dayanıklılığı kazandırır."""
    rad = np.radians(angle_deg)
    cos_a, sin_a = np.cos(rad), np.sin(rad)
    rotated = []
    for i in range(0, len(data_aux), 2):
        dx = data_aux[i] - 0.5
        dy = data_aux[i + 1] - 0.5
        rx = dx * cos_a - dy * sin_a + 0.5
        ry = dx * sin_a + dy * cos_a + 0.5
        rotated.append(float(np.clip(rx, 0.0, 1.0)))
        rotated.append(float(np.clip(ry, 0.0, 1.0)))
    return rotated

print("=" * 60)
print("1. VERİ SETİ DOSYALARI HARİTALANIYOR")
print("=" * 60)

class_files = {}
all_files = os.listdir(DATA_DIR)
for f in all_files:
    if not f.lower().endswith(('.png', '.jpg', '.jpeg')):
        continue
    prefix = f.split('(')[0].strip()
    label = SYMBOL_TO_LETTER.get(prefix, prefix.upper())
    class_files.setdefault(label, []).append(os.path.join(DATA_DIR, f))

print(f"Toplam dosya sayısı: {len(all_files)}")
print(f"Tespit edilen harf sınıfı sayısı: {len(class_files)} (29 Türkçe harf)")
for l in sorted(class_files.keys()):
    print(f"  Harf [{l}]: {len(class_files[l])} resim")

print("\n" + "=" * 60)
print("2. MEDIAPIPE İLE EL EKLEM NOKTALARI ÇIKARILIYOR")
print("=" * 60)

hands = mp_hands.Hands(static_image_mode=True, min_detection_confidence=0.3, max_num_hands=2)
data, labels, hand_counts = [], [], []
skipped_no_hand = 0

for label in sorted(class_files.keys()):
    count = 0
    for img_path in class_files[label]:
        stream = np.fromfile(img_path, dtype=np.uint8)
        img = cv2.imdecode(stream, cv2.IMREAD_COLOR)
        if img is None:
            continue
        res = hands.process(cv2.cvtColor(img, cv2.COLOR_BGR2RGB))
        if not res.multi_hand_landmarks:
            skipped_no_hand += 1
            continue
        num_hands = len(res.multi_hand_landmarks)
        x_, y_ = [], []
        for hl in res.multi_hand_landmarks:
            for lm in hl.landmark:
                x_.append(lm.x)
                y_.append(lm.y)
        norm = normalize_landmarks(x_, y_)
        
        # Orijinal ve ±8 derece döndürülmüş halleriyle veri artırma
        for aug in [norm, rotate_landmarks(norm, -8), rotate_landmarks(norm, 8)]:
            data.append(aug)
            labels.append(label)
            hand_counts.append(num_hands)
            count += 1
    print(f"  [{label}] işlendi -> {count} vektör üretildi")

print(f"\n✅ Toplam üretilen örnek sayısı: {len(data)}")
print(f"⚠️ El bulunamayan resim sayısı: {skipped_no_hand}")

print("\n" + "=" * 60)
print("3. TEK EL VE ÇİFT EL OLARAK AYRIŞTIRMA")
print("=" * 60)

single_data, single_labels = [], []
two_data, two_labels = [], []

for d, l, h in zip(data, labels, hand_counts):
    arr = np.array(d, dtype=np.float32).flatten()
    if h == 1 and len(arr) == 42:
        single_data.append(arr)
        single_labels.append(l)
    elif h == 2 and len(arr) == 84:
        two_data.append(arr)
        two_labels.append(l)

print(f"Tek el veri sayısı  : {len(single_data)}")
print(f"Çift el veri sayısı : {len(two_data)}")

models = {}

def train_and_eval(X, y, title):
    print(f"\n" + "-" * 50)
    print(f"🎯 {title} EĞİTİMİ (%80 Train / %20 Test)")
    print("-" * 50)
    X_train, X_test, y_train, y_test = train_test_split(
        np.asarray(X), np.asarray(y), test_size=0.20, stratify=y, random_state=42
    )
    print(f"  Eğitim Verisi (Train %80): {len(X_train)} örnek")
    print(f"  Test Verisi   (Test  %20): {len(X_test)} örnek")
    print(f"  Sınıf Sayısı: {len(np.unique(y))}")
    
    clf = RandomForestClassifier(
        n_estimators=150,
        max_depth=25,
        min_samples_split=4,
        class_weight='balanced',
        random_state=42,
        n_jobs=-1
    )
    clf.fit(X_train, y_train)
    preds = clf.predict(X_test)
    acc = accuracy_score(y_test, preds)
    print(f"  🏆 TEST BAŞARI ORANI: %{acc * 100:.2f}")
    return clf

if len(single_data) > 0 and len(np.unique(single_labels)) > 1:
    models['single_hand'] = train_and_eval(single_data, single_labels, "TEK EL MODELİ")

if len(two_data) > 0 and len(np.unique(two_labels)) > 1:
    models['two_hand'] = train_and_eval(two_data, two_labels, "ÇİFT EL MODELİ")

print("\n" + "=" * 60)
print("4. MODELİN BACKEND İÇİN KAYDEDİLMESİ")
print("=" * 60)

with open(OUTPUT_MODEL_PATH, "wb") as f:
    pickle.dump({"models": models, "normalized": True}, f)

print(f"✅ Model başarıyla kaydedildi: {OUTPUT_MODEL_PATH}")
print(f"   Model içeriği: {list(models.keys())}")
print("=" * 60)
