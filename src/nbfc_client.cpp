#include "nbfc_client.h"

#include "log.h"
#include "nbfc.h"

#include <QString>
#include <QVariantMap>

NbfcClient::NbfcClient(QObject* parent) : QObject(parent) {}

QVariantList NbfcClient::fans() const {
  return m_fans;
}

bool NbfcClient::daemonRunning() const {
  return m_daemonRunning;
}

bool NbfcClient::readOnly() const {
  return m_readOnly;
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
    m_daemonRunning = false;
    m_readOnly = false;
    emit daemonRunningChanged();
    emit readOnlyChanged();
    return;
  }

  QVariantList fans;
  for (int i = 0; i < info.fan_count; ++i) {
    QVariantMap entry;
    // The daemon reports a real; the slider is integer-only (0-100), so
    // round and clamp here instead of letting fractions reach QML.
    entry["RequestedSpeed"] =
        qBound(0, qRound(info.fans[i].requested_speed), 100);
    entry["AutoMode"] = info.fans[i].auto_mode;
    entry["Name"] =
        info.fans[i].name ? QString::fromUtf8(info.fans[i].name) : QString();
    entry["CurrentSpeed"] = info.fans[i].current_speed;
    entry["Temperature"] = info.fans[i].temperature;
    fans.append(entry);
  }
  // Free memsets the struct: latch read_only before calling it.
  const bool serviceReadOnly = info.read_only;
  NBFC_FreeServiceStatus(&info);

  m_fans = fans;
  emit fansChanged();

  m_daemonRunning = true;
  m_readOnly = serviceReadOnly;
  emit daemonRunningChanged();
  emit readOnlyChanged();
}

void NbfcClient::setFanSpeed(int fan, int speed) {
  // -1 selects auto mode (see nbfc.h); the QML Auto checkbox sends -1.
  // speed is an integer 0-100 (or -1); QML rounds before calling, so no
  // fraction ever reaches the library.
  // check=false: every slider step fires this at the daemon; skipping the
  // reply validation keeps the drag path fast (fire and forget).
  struct NBFC_Error error;
  if (NBFC_SetFanSpeed(fan, (float) speed, false, &error) != 0)
    WARN("Could not set fan speed: %s", error.message);
}