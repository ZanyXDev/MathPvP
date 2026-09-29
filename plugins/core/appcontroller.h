#pragma once
#include <QObject>
#include <QtQml>


class AppController : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
public:
    explicit AppController(QObject *parent = nullptr);
    ~AppController() override = default; // Явное определение по умолчанию

    Q_INVOKABLE void initialize();          // старт приложения
    Q_INVOKABLE void saveSetting();         // сохранить все данные

signals:
    void showToastMessage(const QString &message);    
private:

};
