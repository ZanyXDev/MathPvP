#include <QDebug>
#include <QVariantMap>
#include <QVariantList>
#include "appcontroller.h"



AppController::AppController(QObject *parent)
    : QObject(parent)
{
#ifdef QT_DEBUG
    qDebug() << "[INIT_ORDER] >>> AppController created at"
             << QTime::currentTime().toString("hh:mm:ss.zzz")
             << ", instance:" << this;
#endif

}

void AppController::initialize()
{

}

void AppController::saveSetting()
{
    
}


