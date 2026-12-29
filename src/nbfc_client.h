#ifndef NBFC_PLASMA_NBFC_CLIENT_H_
#define NBFC_PLASMA_NBFC_CLIENT_H_

#include <QObject>
// QML_ELEMENT lives in different headers depending on the Qt6 version.
#if __has_include(<qqmlintegration.h>)
#include <qqmlintegration.h>
#else
#include <qqmlregistration.h>
#endif
#include <QVariantList>

// Thin QML bridge around the vendored nbfc client library (nbfc.h): the
// library resolves the daemon socket itself and speaks the nbfc protocol;
// this class only adapts it to QML (property/invokable surface).
class NbfcClient : public QObject {
  Q_OBJECT
  QML_ELEMENT

  Q_PROPERTY(QVariantList fans READ fans NOTIFY fansChanged)
  // Whether the last status query reached the daemon; false makes the
  // popup show "NBFC-Linux not running" instead of the fan rows.
  Q_PROPERTY(bool daemonRunning READ daemonRunning NOTIFY daemonRunningChanged)
  Q_PROPERTY(bool readOnly READ readOnly NOTIFY readOnlyChanged)

public:
  explicit NbfcClient(QObject* parent = nullptr);

  QVariantList fans() const;
  bool daemonRunning() const;
  bool readOnly() const;

  Q_INVOKABLE void refresh();
  // speed: integer 0-100, or -1 for auto mode. Fractions never cross into
  // the client bridge.
  Q_INVOKABLE void setFanSpeed(int fan, int speed);

signals:
  void fansChanged();
  void daemonRunningChanged();
  void readOnlyChanged();

private:
  QVariantList m_fans;
  bool m_daemonRunning = false;
  bool m_readOnly = false;
};

#endif