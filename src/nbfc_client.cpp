#include "nbfc_client.h"

#include "log.h"
#include "service_control.h"

#include <QProcess>
#include <QVariantMap>

#define NBFC_PLASMA_MAX_FANS 256

NbfcClient::NbfcClient(QObject* parent) : QObject(parent) {}

QVariantList NbfcClient::fans() const {
  return m_fans;
}

QString NbfcClient::socket_path() {
  if (! m_socket_path.isEmpty())
    return m_socket_path;

  // Like the XFCE tray: ask the nbfc client where the daemon listens.
  QProcess nbfc;
  nbfc.start("nbfc", {"show-variable", "socket_file"});
  if (! nbfc.waitForStarted() || ! nbfc.waitForFinished()) {
    WARN("Could not run 'nbfc show-variable socket_file'");
    return QString();
  }

  const QString path = QString::fromUtf8(nbfc.readAllStandardOutput()).trimmed();
  if (path.isEmpty())
    WARN("'nbfc show-variable socket_file' returned an empty path");

  m_socket_path = path;
  return m_socket_path;
}

void NbfcClient::refresh() {
  m_fans = {};
  emit fansChanged();

  const QString path = socket_path();
  if (path.isEmpty())
    return;

  char* buf = NULL;
  const nx_json* response = NULL;
  if (ServiceStatus(path.toUtf8().constData(), &response, &buf) != 0)
    return;

  QVariantList fans;
  const nx_json* fans_json = nx_json_get(response, "Fans");
  if (fans_json) {
    int fan_index = 0;
    for (const nx_json* fan = fans_json->val.children.first; fan; fan = fan->next) {
      if (fan_index >= NBFC_PLASMA_MAX_FANS) {
        WARN("Daemon reports more than %d fans; ignoring the rest", NBFC_PLASMA_MAX_FANS);
        break;
      }

      double speed = 100.0;
      bool auto_mode = false;

      const nx_json* requested_speed_json = nx_json_get(fan, "RequestedSpeed");
      if (requested_speed_json &&
          (requested_speed_json->type == NX_JSON_DOUBLE ||
           requested_speed_json->type == NX_JSON_INTEGER))
        speed = requested_speed_json->type == NX_JSON_INTEGER
          ? requested_speed_json->val.i
          : requested_speed_json->val.dbl;

      const nx_json* auto_mode_json = nx_json_get(fan, "AutoMode");
      if (auto_mode_json && auto_mode_json->type == NX_JSON_BOOL)
        auto_mode = auto_mode_json->val.u;

      QVariantMap entry;
      entry["RequestedSpeed"] = speed;
      entry["AutoMode"] = auto_mode;
      fans.append(entry);

      ++fan_index;
    }
  }

  nx_json_free(response);
  free(buf);

  m_fans = fans;
  emit fansChanged();
}

void NbfcClient::setFanSpeed(int fan, double speed) {
  const QString path = socket_path();
  if (path.isEmpty())
    return;

  SetFanSpeed(path.toUtf8().constData(), fan, (float) speed);
}