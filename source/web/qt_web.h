/* qt_web.h - the classes of Qt 5.1 and its WebKit that the browser uses, declared by hand like those in view/qt_min.h: for the names and the
 * order of the virtual functions, which are those of Qt 5.1.0's qwebpage.h. Do not reorder them. */
#pragma once
#include "../view/qt_min.h"

class QPainter;
class QPaintDevice;
class QNetworkRequest;
class QStringList;
class QSize { public: int w, h; };
class QPointF { public: float x, y; };                          /* qreal is a float on the unit */

namespace Qt {
enum MouseButton { NoButton, LeftButton };
enum FocusReason { MouseFocusReason, OtherFocusReason = 7 };
}

class QCoreApplication { public: static void quit(); };
class QApplication { public: QApplication(int &argc, char **argv, int flags); static int exec(); };

class QMouseEvent {
public:
  QMouseEvent(QEvent::Type type, const QPointF &at, Qt::MouseButton button, QFlags<Qt::MouseButton> held, QFlags<Qt::KeyboardModifier> mods);
  char room[96];
};
class QFocusEvent { public: QFocusEvent(QEvent::Type type, Qt::FocusReason reason); char room[96]; };

class QImage {
public:
  enum Format { Format_RGB32 = 4 };
  QImage(unsigned char *data, int w, int h, int bytes_per_line, Format f, void (*cleanup)(void *), void *info);
  virtual ~QImage();
  void fill(unsigned pixel);
};
class QPainter { public: explicit QPainter(QPaintDevice *d); ~QPainter(); };
class QRegion { public: enum RegionType { Rectangle }; QRegion(int x, int y, int w, int h, RegionType t); ~QRegion(); };

namespace QSsl { enum EncodingFormat { Pem, Der }; }
class QSslSocket { public: static bool supportsSsl(); };

class QIODevice { public: QString errorString() const; };
class QNetworkReply : public QIODevice { public: enum NetworkError { NoError }; NetworkError error() const; };
class QNetworkProxy {
public:
  enum ProxyType { DefaultProxy, Socks5Proxy, NoProxy };
  QNetworkProxy(ProxyType type, const QString &host, unsigned short port, const QString &user, const QString &password);
  void *d;
};
class QNetworkAccessManager : public QObject {
public:
  void setProxy(const QNetworkProxy &proxy);
  enum NetworkAccessibility { NotAccessible, Accessible };
  void setNetworkAccessible(NetworkAccessibility a);
};

class QWebSettings { public: enum WebAttribute { LocalStorageEnabled = 13 }; void setAttribute(WebAttribute a, bool on); };

class QWebFrame {
public:
  void load(const QUrl &url);
  void setHtml(const QString &html, const QUrl &base);
  QUrl requestedUrl() const;
  QVariant evaluateJavaScript(const QString &script);
  void render(QPainter *p, const QRegion &clip);
};

class QWebPage : public QObject {
public:
  enum NavigationType { NavigationTypeLinkClicked };
  enum WebAction { Back = 8, Forward, Stop, Reload };
  enum WebWindowType { WebBrowserWindow, WebModalDialog };
  enum Extension { ChooseMultipleFilesExtension, ErrorPageExtension };
  class ExtensionOption {};
  class ExtensionReturn {};
  explicit QWebPage(QObject *parent);
  const QMetaObject *metaObject() const override;
  void *qt_metacast(const char *name) override;
  int qt_metacall(QMetaObject::Call call, int id, void **args) override;
  ~QWebPage() override;
  QWebFrame *mainFrame() const;
  QWebSettings *settings() const;
  QNetworkAccessManager *networkAccessManager() const;
  virtual void triggerAction(WebAction action, bool checked);
  void setViewportSize(const QSize &size) const;
  bool event(QEvent *e) override;
  virtual bool extension(Extension e, const ExtensionOption *option, ExtensionReturn *out);
  virtual bool supportsExtension(Extension e) const;
  virtual bool shouldInterruptJavaScript();
protected:
  virtual QWebPage *createWindow(WebWindowType type);
  virtual QObject *createPlugin(const QString &id, const QUrl &url, const QStringList &names, const QStringList &values);
  virtual bool acceptNavigationRequest(QWebFrame *frame, const QNetworkRequest &request, NavigationType type);
  virtual QString chooseFile(QWebFrame *frame, const QString &old);
  virtual void javaScriptAlert(QWebFrame *frame, const QString &text);
  virtual bool javaScriptConfirm(QWebFrame *frame, const QString &text);
  virtual bool javaScriptPrompt(QWebFrame *frame, const QString &text, const QString &first, QString *result);
  virtual void javaScriptConsoleMessage(const QString &text, int line, const QString &source);
  virtual QString userAgentForUrl(const QUrl &url) const;
private:
  void *d;
};
