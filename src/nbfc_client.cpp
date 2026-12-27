#include "nbfc_client.h"

#include "log.h"
#include "nbfc.h"

#include <QVariantMap>

NbfcClient::NbfcClient(QObject* parent) : QObject(parent) {}

QVariantList NbfcClient::fans() const {
  return m_fans;
}

void NbfcClient::refresh() {
  m_fans = {};
  emit fansChanged();

  // The library resolves the daemon socket itself (popen "nbfc show-variable
  // socket_file") and is not thread-safe; the QML engine calls us from the
  // GUI thread only.
  struct NBFC_ServiceInfo info;
  struct NBFC_Error error;
  if (NBFC_GetServiceStatus(&info, &error) != 0) {
    WARN("Could not get service status: %s", error.message);
    return;
  }

  QVariantList fans;
  for (int i = 0; i < info.fan_count; ++i) {
    QVariantMap entry;
    entry["RequestedSpeed"] = info.fans[i].requested_speed;
    entry["AutoMode"] = info.fans[i].auto_mode;
    fans.append(entry);
  }
  NBFC_FreeServiceStatus(&info);

  m_fans = fans;
  emit fansChanged();
}

void NbfcClient::setFanSpeed(int fan, double speed) {
  // -1 selects auto mode (see nbfc.h); the QML Auto checkbox sends -1.
  // check=false: every slider step fires this at the daemon; skipping the
  // reply validation keeps the drag path fast (fire and forget).
  struct NBFC_Error error;
  if (NBFC_SetFanSpeed(fan, (float) speed, false, &error) != 0)
    WARN("Could not set fan speed: %s", error.message);
}