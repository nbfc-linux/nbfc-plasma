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

public:
  explicit NbfcClient(QObject* parent = nullptr);

  QVariantList fans() const;

  Q_INVOKABLE void refresh();
  Q_INVOKABLE void setFanSpeed(int fan, double speed);

signals:
  void fansChanged();

private:
  QVariantList m_fans;
};

#endif