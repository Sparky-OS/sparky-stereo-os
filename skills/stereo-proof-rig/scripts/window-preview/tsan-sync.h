// SPDX-License-Identifier: MIT
// tsan-sync.h (row 1309, continuation 4): the layers' locks as the standard library's, which the thread sanitizer follows
#pragma once
#include <condition_variable>
#include <mutex>
using TsanMutex = std::mutex;
class TsanLocker
{
public:
    explicit TsanLocker(std::mutex *mutex)
        : m_lock(*mutex)
    {
    }
    void unlock()
    {
        m_lock.unlock();
    }

private:
    std::unique_lock<std::mutex> m_lock;
};
class TsanCondition
{
public:
    void wait(std::mutex *mutex)
    {
        std::unique_lock<std::mutex> lock(*mutex, std::adopt_lock);
        m_condition.wait(lock);
        lock.release();
    }
    void wakeAll()
    {
        m_condition.notify_all();
    }

private:
    std::condition_variable m_condition;
};

// the layers' thread: the same calls over std::thread (the sanitizer loses track of a QThread's end inside Qt)
#include <QString>
#include <memory>
#include <thread>
class TsanThread
{
public:
    virtual ~TsanThread() = default;
    void setObjectName(const QString &)
    {
    }
    void start()
    {
        m_thread = std::thread([this] {
            self() = this;
            run();
        });
    }
    void wait()
    {
        m_thread.join();
    }
    static TsanThread *currentThread()
    {
        return self();
    }

protected:
    virtual void run() = 0;

private:
    static TsanThread *&self()
    {
        static thread_local TsanThread *thread = nullptr;
        return thread;
    }
    std::thread m_thread;
};
