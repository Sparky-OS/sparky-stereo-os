// SPDX-License-Identifier: GPL-2.0-or-later
/*
 * v4l2-grab: a plain V4L2 capture program for the camera rig (row 682). It keeps the mode the camera holds (VIDIOC_G_FMT,
 * VIDIOC_G_PARM) unless a mode is named, streams N frames with MMAP buffers, writes each frame as the driver delivered it
 * (bytesused) to OUTDIR/frame-K.raw, and prints the mode, the frames, the sequence gaps and the measured rate.
 * usage: v4l2-grab DEVICE N OUTDIR [FOURCC WIDTH HEIGHT [FPS]]
 */
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>
#include <linux/videodev2.h>

static int xioctl(int f, unsigned long r, void *a)
{
	int e;
	do
		e = ioctl(f, r, a);
	while (e < 0 && errno == EINTR);
	return e;
}

static double now(void)
{
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return t.tv_sec + t.tv_nsec / 1e9;
}

int main(int argc, char **argv)
{
	if (argc != 4 && argc != 7 && argc != 8) {
		fprintf(stderr, "usage: %s DEVICE N OUTDIR [FOURCC WIDTH HEIGHT [FPS]]\n", argv[0]);
		return 2;
	}
	int n = atoi(argv[2]);
	int fd = open(argv[1], O_RDWR);
	if (fd < 0) {
		perror(argv[1]);
		return 1;
	}
	struct v4l2_format f = { .type = V4L2_BUF_TYPE_VIDEO_CAPTURE };
	struct v4l2_streamparm sp = { .type = V4L2_BUF_TYPE_VIDEO_CAPTURE };
	if (argc >= 7) {
		f.fmt.pix.pixelformat = v4l2_fourcc(argv[4][0], argv[4][1], argv[4][2], argv[4][3]);
		f.fmt.pix.width = atoi(argv[5]);
		f.fmt.pix.height = atoi(argv[6]);
		if (xioctl(fd, VIDIOC_S_FMT, &f) < 0)
			perror("VIDIOC_S_FMT");
		if (argc == 8) {
			sp.parm.capture.timeperframe.numerator = 1;
			sp.parm.capture.timeperframe.denominator = atoi(argv[7]);
			if (xioctl(fd, VIDIOC_S_PARM, &sp) < 0)
				perror("VIDIOC_S_PARM");
		}
	}
	xioctl(fd, VIDIOC_G_FMT, &f);
	xioctl(fd, VIDIOC_G_PARM, &sp);
	printf("mode %.4s %ux%u %g fps, sizeimage %u\n", (char *)&f.fmt.pix.pixelformat, f.fmt.pix.width, f.fmt.pix.height,
	       sp.parm.capture.timeperframe.numerator ? (double)sp.parm.capture.timeperframe.denominator / sp.parm.capture.timeperframe.numerator : 0.0,
	       f.fmt.pix.sizeimage);
	struct v4l2_requestbuffers rb = { .count = 4, .type = V4L2_BUF_TYPE_VIDEO_CAPTURE, .memory = V4L2_MEMORY_MMAP };
	if (xioctl(fd, VIDIOC_REQBUFS, &rb) < 0) {
		perror("VIDIOC_REQBUFS");
		return 1;
	}
	void *mem[8];
	for (unsigned i = 0; i < rb.count && i < 8; i++) {
		struct v4l2_buffer b = { .index = i, .type = V4L2_BUF_TYPE_VIDEO_CAPTURE, .memory = V4L2_MEMORY_MMAP };
		xioctl(fd, VIDIOC_QUERYBUF, &b);
		mem[i] = mmap(NULL, b.length, PROT_READ | PROT_WRITE, MAP_SHARED, fd, b.m.offset);
		xioctl(fd, VIDIOC_QBUF, &b);
	}
	int type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
	if (xioctl(fd, VIDIOC_STREAMON, &type) < 0) {
		perror("VIDIOC_STREAMON");
		return 1;
	}
	double t0 = 0, t1 = 0;
	unsigned last_seq = 0, gaps = 0, errors = 0;
	int got = 0;
	while (got < n) {
		struct pollfd p = { .fd = fd, .events = POLLIN };
		if (poll(&p, 1, 5000) <= 0) {
			printf("timeout after %d frames\n", got);
			break;
		}
		struct v4l2_buffer b = { .type = V4L2_BUF_TYPE_VIDEO_CAPTURE, .memory = V4L2_MEMORY_MMAP };
		if (xioctl(fd, VIDIOC_DQBUF, &b) < 0) {
			perror("VIDIOC_DQBUF");
			break;
		}
		if (got == 0)
			t0 = now();
		else if (b.sequence != last_seq + 1)
			gaps++;
		errors += !!(b.flags & V4L2_BUF_FLAG_ERROR);
		last_seq = b.sequence;
		t1 = now();
		char path[512];
		snprintf(path, sizeof path, "%s/frame-%d.raw", argv[3], got);
		FILE *o = fopen(path, "wb");
		if (o) {
			fwrite(mem[b.index], 1, b.bytesused, o);
			fclose(o);
		}
		got++;
		xioctl(fd, VIDIOC_QBUF, &b);
	}
	xioctl(fd, VIDIOC_STREAMOFF, &type);
	printf("frames %d, sequence gaps %u, error flags %u, rate %.2f fps\n", got, gaps, errors,
	       got > 1 && t1 > t0 ? (got - 1) / (t1 - t0) : 0.0);
	close(fd);
	return got == n ? 0 : 1;
}
