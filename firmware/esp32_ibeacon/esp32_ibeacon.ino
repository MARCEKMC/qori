/*
 * QORI - iBeacon ESP32 (robusto, byte-exacto).
 *
 * Convierte un ESP32 DevKit en un faro iBeacon BLE que la app Qori detecta por
 * proximidad. Diseñado para ser fiable en ESP32 Arduino core 2.x y 3.x:
 *   - Construye el anuncio BYTE A BYTE y lo emite con la API GAP cruda
 *     (esp_ble_gap_config_adv_data_raw): sin depender de BLEBeacon, que cambia
 *     entre versiones.
 *   - DESACTIVA el detector de brownout: evita reinicios por caída de voltaje
 *     cuando el radio BLE consume corriente (causa típica de "no se ve").
 *   - Informa por Serial si está emitiendo o si falló (latido cada 3 s).
 *
 * Tabla:  MAJOR (sitio): 1=Piedra12, 2=Machu Picchu, 3=Vinicunca, 4=Catedral.
 *         MINOR (subparte): ej. Machu Picchu / Templo del Sol = 2/7.
 *
 * Subir: Arduino IDE -> Board "ESP32 Dev Module" -> puerto COM -> Upload.
 * Abre el Monitor Serie a 115200 para verificar.
 */

#include "BLEDevice.h"
#include "esp_gap_ble_api.h"
#include "soc/soc.h"
#include "soc/rtc_cntl_reg.h"

// ===== CONFIG (cambia estos dos para otra zona) =====
#define SITE_MAJOR     2
#define SUBPART_MINOR  7
// ====================================================

// Anuncio iBeacon COMPLETO y crudo: Flags + Manufacturer Specific Data (Apple).
// UUID del proyecto: 8C0C66A2-8520-4486-B3D9-541FDDAB7F7E
static uint8_t adv_raw[30] = {
  0x02, 0x01, 0x06,                   // Flags: LE General Discoverable, solo BLE
  0x1A, 0xFF, 0x4C, 0x00, 0x02, 0x15, // len 26, Mfg Specific, Apple 0x004C, iBeacon
  0x8C, 0x0C, 0x66, 0xA2, 0x85, 0x20, 0x44, 0x86,
  0xB3, 0xD9, 0x54, 0x1F, 0xDD, 0xAB, 0x7F, 0x7E, // UUID (16 bytes)
  (uint8_t)((SITE_MAJOR >> 8) & 0xFF),    (uint8_t)(SITE_MAJOR & 0xFF),     // Major
  (uint8_t)((SUBPART_MINOR >> 8) & 0xFF), (uint8_t)(SUBPART_MINOR & 0xFF),  // Minor
  0xC5                                   // Measured Power = -59 dBm (RSSI a 1 m)
};

static esp_ble_adv_params_t adv_params = {
  .adv_int_min       = 0x20,                 // 20 ms
  .adv_int_max       = 0x40,                 // 40 ms
  .adv_type          = ADV_TYPE_NONCONN_IND, // faro no conectable
  .own_addr_type     = BLE_ADDR_TYPE_PUBLIC,
  .channel_map       = ADV_CHNL_ALL,
  .adv_filter_policy = ADV_FILTER_ALLOW_SCAN_ANY_CON_ANY,
};

static void gap_cb(esp_gap_ble_cb_event_t event, esp_ble_gap_cb_param_t *param) {
  if (event == ESP_GAP_BLE_ADV_DATA_RAW_SET_COMPLETE_EVT) {
    esp_ble_gap_start_advertising(&adv_params);
  } else if (event == ESP_GAP_BLE_ADV_START_COMPLETE_EVT) {
    if (param->adv_start_cmpl.status == ESP_BT_STATUS_SUCCESS) {
      Serial.println("Emitiendo senal iBeacon... (faro activo)");
    } else {
      Serial.printf("ERROR al iniciar el anuncio BLE (status %d)\n",
                    param->adv_start_cmpl.status);
    }
  }
}

void setup() {
  // 1) Desactiva el detector de brownout (evita reinicios por voltaje).
  WRITE_PERI_REG(RTC_CNTL_BROWN_OUT_REG, 0);

  Serial.begin(115200);
  delay(300);
  Serial.println("\n=== QORI iBeacon ===");
  Serial.println("UUID : 8C0C66A2-8520-4486-B3D9-541FDDAB7F7E");
  Serial.printf("MAJOR (sitio): %d  MINOR (subparte): %d\n", SITE_MAJOR, SUBPART_MINOR);

  // 2) Inicializa el radio y emite el anuncio crudo.
  BLEDevice::init("QoriBeacon");
  esp_ble_gap_register_callback(gap_cb);
  esp_ble_gap_config_adv_data_raw(adv_raw, sizeof(adv_raw));
}

void loop() {
  // Latido: si ves esto repetirse cada 3 s, el ESP32 NO se está reiniciando.
  delay(3000);
  Serial.println("iBeacon activo...");
}
