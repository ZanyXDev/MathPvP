#include  <QTime>
#include "notifypermission.h"

NotifyPermission::NotifyPermission(QObject *parent)
    : QObject(parent)
{
#ifdef QT_DEBUG
    qDebug() << "[INIT_ORDER] >>> NotifyPermission created at"
             << QTime::currentTime().toString("hh:mm:ss.zzz")
             << ", instance:" << this;
#endif

}



