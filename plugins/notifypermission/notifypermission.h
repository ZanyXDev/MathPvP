#pragma once
#include <QObject>
#include <QtQml>


class NotifyPermission : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
public:
    explicit NotifyPermission(QObject *parent = nullptr);
    ~NotifyPermission() override = default; // Явное определение по умолчанию

private:

};
