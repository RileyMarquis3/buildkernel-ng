%define version 1.06
Summary:		Builds a Linux kernel from the source and patches.
Name:			buildkernel
Version:		%{version}
Release:		1
Copyright:		GPL
Group:			Development/Building
Source:			ftp://buildkernel.stearns.org/pub/buildkernel/buildkernel-%{version}.tar.gz
URL:			http://www.pobox.com/~wstearns/buildkernel/index.html
Vendor:			William Stearns
Packager:		William Stearns <wstearns@pobox.com>
BuildRoot:		/tmp/buildkernel-broot
Buildarch:		noarch
Prereq:			samlib

%description
Buildkernel allows a user to build a new Linux kernel from the source
files and patches.  Its strength is that it understands the build process. 
This means novices to the build process can build a new kernel without
having to understand all the intricacies of the process.  Experienced
users can use this to automate the process of building a number of
kernels, allowing you to experiment with new patches and beta kernels with
much less attention. 

%prep
%setup

%build

%install
if [ "$RPM_BUILD_ROOT" = "/tmp/buildkernel-broot" ]; then
	rm -rf $RPM_BUILD_ROOT
	install -d $RPM_BUILD_ROOT/etc
	install -d $RPM_BUILD_ROOT/usr
	install -d $RPM_BUILD_ROOT/usr/bin
	install -d $RPM_BUILD_ROOT/var
	install -d $RPM_BUILD_ROOT/var/lib
	install -d $RPM_BUILD_ROOT/var/lib/buildkernel
	make DESTDIR=$RPM_BUILD_ROOT install
else
	echo Invalid Buildroot
	exit 1
fi

%clean
if [ "$RPM_BUILD_ROOT" = "/tmp/buildkernel-broot" ]; then
	rm -rf $RPM_BUILD_ROOT
else
	echo Invalid Buildroot
	exit 1
fi
		

%files
%doc COPYING QUICKSTART TURBOSTART-NEWESTSTABLE buildkernel.doc index.html buildkernel.lsm sample.bklog
%attr(644,root,root)	%config	/etc/bkrc
%attr(755,root,root)			/usr/bin/buildkernel
%attr(755,root,root)	%dir	/var/lib/buildkernel
%attr(755,root,root)			/var/lib/buildkernel/bkrun-alsa
%attr(755,root,root)			/var/lib/buildkernel/bkrun-cipe
%attr(755,root,root)			/var/lib/buildkernel/bkrun-cml2
%attr(755,root,root)			/var/lib/buildkernel/bkrun-freeswan
%attr(755,root,root)			/var/lib/buildkernel/bkrun-iptables
%attr(755,root,root)			/var/lib/buildkernel/bkrun-pctel

#%attr(755,root,root)			/var/lib/buildkernel/bkrun-ltmodem	#not done
#%attr(755,root,root)			/var/lib/buildkernel/cipe-options
#%attr(755,root,root)			/var/lib/buildkernel/freeswan-options
