#include "kit.h"
#include <QCoreApplication>
#include <QImage>
#include <QTextStream>
#include <QElapsedTimer>
#ifndef APP_SOFTWARE
#include <d3d11.h>
#include <wrl/client.h>

using Microsoft::WRL::ComPtr;
// Exercise actual device work and read back a small target for byte comparison.
static QImage draw(D3D_DRIVER_TYPE type) {
    ComPtr<ID3D11Device> device;
    ComPtr<ID3D11DeviceContext> context;
    D3D_FEATURE_LEVEL level{};
    if (FAILED(D3D11CreateDevice(nullptr,type,nullptr,0,nullptr,0,D3D11_SDK_VERSION,
                                 &device,&level,&context)) || level<D3D_FEATURE_LEVEL_10_0) return {};
    D3D11_TEXTURE2D_DESC desc{};
    desc.Width=320; desc.Height=180;
    desc.MipLevels=desc.ArraySize=desc.SampleDesc.Count=1;
    desc.Format=DXGI_FORMAT_R8G8B8A8_UNORM;
    desc.BindFlags=D3D11_BIND_RENDER_TARGET;
    ComPtr<ID3D11Texture2D> target, staging;
    ComPtr<ID3D11RenderTargetView> view;
    if (FAILED(device->CreateTexture2D(&desc,nullptr,&target)) ||
        FAILED(device->CreateRenderTargetView(target.Get(),nullptr,&view))) return {};
    const float cyan[]{0,1,1,1};
    context->ClearRenderTargetView(view.Get(),cyan);
    desc.BindFlags=0;
    desc.Usage=D3D11_USAGE_STAGING;
    desc.CPUAccessFlags=D3D11_CPU_ACCESS_READ;
    if (FAILED(device->CreateTexture2D(&desc,nullptr,&staging))) return {};
    context->CopyResource(staging.Get(),target.Get());
    D3D11_MAPPED_SUBRESOURCE mapped{};
    if (FAILED(context->Map(staging.Get(),0,D3D11_MAP_READ,0,&mapped))) return {};
    QImage result=QImage(static_cast<uchar*>(mapped.pData),320,180,
                         int(mapped.RowPitch),QImage::Format_RGBA8888).copy();
    context->Unmap(staging.Get(),0);
    return result;
}
#endif

int main(int argc,char **argv) {
    if (!kitMatches()) return 10;
    QCoreApplication app(argc,argv);
    QImage reference(320,180,QImage::Format_RGBA8888);
    reference.fill(Qt::cyan);
    QElapsedTimer timer;
    timer.start();
    QImage image;
    QString backend;
#ifndef APP_SOFTWARE
    backend="D3D11";
    if (!app.arguments().contains("--software")) {
        if (!app.arguments().contains("--warp")) image=draw(D3D_DRIVER_TYPE_HARDWARE);
        if (image.isNull()) { backend="WARP"; image=draw(D3D_DRIVER_TYPE_WARP); }
    }
#endif
    if (image.isNull()) {
        backend="QImage CPU";
        image=QImage(320,180,QImage::Format_RGBA8888);
        image.fill(Qt::cyan);
    }
    QTextStream(stdout) << backend << " create, clear and readback ns=" << timer.nsecsElapsed() << '\n';
    return image==reference ? 0 : 1;
}
