// One process per test case keeps TLS sessions, connections and test roots isolated.
#include <QCoreApplication>
#include <QDebug>
#include <QEventLoop>
#include <QNetworkAccessManager>
#include <QNetworkProxy>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QSslCertificate>
#include <QSslConfiguration>
#include <QSslError>
#include <QSslSocket>
#include <QTimer>
#include <cstdio>

#if !QT_CONFIG(ssl) || !QT_CONFIG(schannel)
#error Build this test with the Schannel-enabled Qt kit.
#endif
static_assert(QT_VERSION == QT_VERSION_CHECK(5, 15, 19));

namespace {
constexpr int timeoutMs = 20000;
const QString address = QStringLiteral("127.0.0.1");
const QString identity = QStringLiteral("localhost");

bool verifiedChain(const QSslConfiguration &session, const QSslCertificate &root)
{
    const auto chain = session.peerCertificateChain();
    return session.sessionProtocol() == QSsl::TlsV1_2 && chain.size() == 2
        && !chain.first().isNull() && chain.last() == root;
}

bool tls(quint16 port, const QSslConfiguration &config, const QSslCertificate &root)
{
    QSslSocket socket;
    socket.setProxy(QNetworkProxy::NoProxy);
    socket.setSslConfiguration(config);
    socket.connectToHostEncrypted(address, port, identity);
    if (!socket.waitForEncrypted(timeoutMs) || !socket.isEncrypted()
        || !socket.sslHandshakeErrors().isEmpty() || !verifiedChain(socket.sslConfiguration(), root)) {
        qWarning() << "TLS handshake" << socket.errorString() << socket.sslHandshakeErrors();
        return false;
    }
    if (socket.write("ping\r\n") != 6)
        return false;
    while (!socket.canReadLine()) {
        if (!socket.waitForReadyRead(timeoutMs))
            return false;
    }
    return socket.readLine() == "pong\r\n";
}

bool https(const QString &test, quint16 port, const QSslConfiguration &config, const QSslCertificate &root)
{
    QNetworkAccessManager manager;
    manager.setProxy(QNetworkProxy::NoProxy);
    QNetworkRequest request{QUrl(QStringLiteral("https://127.0.0.1:%1/check").arg(port))};
    // Only the TLS reference name varies. DNS, redirects and HTTP proxies are out of scope.
    request.setPeerVerifyName(test == "wrong-name" ? QStringLiteral("wrong.invalid") : identity);
    request.setSslConfiguration(config);
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::ManualRedirectPolicy);
    request.setAttribute(QNetworkRequest::Http2AllowedAttribute, false);
    request.setTransferTimeout(timeoutMs);

    QEventLoop loop;
    QList<QSslError> errors;
    bool encrypted = false;
    QSslConfiguration session;
    auto *reply = manager.get(request);
    QObject::connect(reply, &QNetworkReply::encrypted, &loop, [&] {
        encrypted = true;
        // Capture the negotiated session before Connection: close tears down the socket.
        session = reply->sslConfiguration();
    });
    QObject::connect(reply, &QNetworkReply::sslErrors, &loop,
                     [&](const QList<QSslError> &list) { errors.append(list); });
    QObject::connect(reply, &QNetworkReply::finished, &loop, &QEventLoop::quit);
    QTimer::singleShot(timeoutMs, reply, &QNetworkReply::abort);
    if (!reply->isFinished())
        loop.exec();

    const auto status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute);
    if (test == "https") {
        const auto body = reply->readAll();
        if (encrypted && errors.isEmpty() && reply->error() == QNetworkReply::NoError
            && verifiedChain(session, root) && status.toInt() == 200 && body == "schannel-ok")
            return true;
        qWarning() << "HTTPS session" << session.sessionProtocol()
                   << "chain size" << session.peerCertificateChain().size() << "body" << body;
    } else if (!encrypted && !status.isValid() && reply->bytesAvailable() == 0
               && reply->error() == QNetworkReply::SslHandshakeFailedError && !errors.isEmpty()) {
        // A timeout, generic transport error, or unrelated certificate error must fail the test.
        for (const auto &error : errors) {
            const auto reason = error.error();
            const bool untrusted = reason == QSslError::CertificateUntrusted
                || reason == QSslError::UnableToGetIssuerCertificate;
            if (test == "wrong-name" ? reason != QSslError::HostNameMismatch : !untrusted) {
                qWarning() << "Unexpected certificate error" << error;
                return false;
            }
        }
        return true;
    }
    qWarning() << test << reply->error() << reply->errorString() << errors
               << "encrypted" << encrypted << "status" << status;
    return false;
}
} // namespace

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    const auto args = app.arguments();
    const auto backend = QSslSocket::sslLibraryVersionString();
    if (qstrcmp(qVersion(), "5.15.19") != 0 || !QSslSocket::supportsSsl()
        || !backend.startsWith(QStringLiteral("Secure Channel,"))) {
        qWarning() << "Expected Qt 5.15.19 with Schannel" << qVersion() << backend;
        return 1;
    }
    if (args.size() == 2 && args[1] == "--backend") {
        qInfo() << qVersion() << backend;
        return 0;
    }
    if (args.size() != 4)
        return 2;
    const QString test = args[1];
    const auto port = args[2].toUShort();
    const QSslCertificate root(QByteArray::fromBase64(args[3].toLatin1()), QSsl::Der);
    if (!port || root.isNull()
        || (test != "tls" && test != "https" && test != "untrusted" && test != "wrong-name"))
        return 2;

    auto config = QSslConfiguration::defaultConfiguration();
    config.setProtocol(QSsl::TlsV1_2);
    config.setPeerVerifyMode(QSslSocket::VerifyPeer);
    if (test != "untrusted")
        config.setCaCertificates({root});
    const bool ok = test == "tls" ? tls(port, config, root) : https(test, port, config, root);
    if (!ok)
        return 3;
    std::printf("%s Qt %s %d-bit %s\n", qPrintable(test), qVersion(), int(sizeof(void *) * 8), qPrintable(backend));
    return 0;
}
