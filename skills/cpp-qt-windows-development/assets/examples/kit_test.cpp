#include <QtTest/QtTest>
#include "kit.h"

class KitTest final : public QObject {
    Q_OBJECT
private slots:
    void loadedLibrary() { QVERIFY(kitMatches()); }
    void queuedDelivery() {
        QTimer timer;
        timer.setSingleShot(true);
        QSignalSpy spy(&timer, &QTimer::timeout);
        timer.start(10);
        QVERIFY(spy.wait(1000));
        QCOMPARE(spy.count(), 1);
    }
};
QTEST_GUILESS_MAIN(KitTest)
#include "kit_test.moc"
