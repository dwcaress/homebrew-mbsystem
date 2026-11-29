class MbsystemBeta < Formula
  desc "MB-System seafloor mapping software (Homebrew formula for beta test distributions)"
  homepage "https://www.mbari.org/technology/mb-system/"
  url "https://github.com/dwcaress/MB-System/archive/refs/tags/5.8.3beta32.tar.gz"
  sha256 "d96554a9514436eaa750426865157c00ccfa51c635fee4de59d8f610cac04dba"
  license "GPL-3.0-or-later"
  head "https://github.com/dwcaress/MB-System.git", branch: "master"

  depends_on "cmake" => :build
  depends_on "pkg-config" => :build

  depends_on "fftw"
  depends_on "gdal"
  depends_on "netcdf"
  depends_on "gmt"
  depends_on "ghostscript"
  depends_on "proj"
  depends_on "libx11"
  depends_on "libxt"
  depends_on "openmotif"
  depends_on "dwcaress/mbsystem/mb-mesa"
  depends_on "dwcaress/mbsystem/mb-mesa-glu"
  depends_on "opencv"
  depends_on "qt@6"
  depends_on "vtk"

  def install
    # Set up build directory
    mkdir "build" do
      args = %W[
        -DCMAKE_INSTALL_PREFIX=#{prefix}
        -DCMAKE_BUILD_TYPE=Release
        -DmacosUseMbMesa=ON
        -DMBMESA_PREFIX=#{Formula["mb-mesa"].opt_prefix}
        -DMBMESAGLU_PREFIX=#{Formula["mb-mesa-glu"].opt_prefix}
        -DbuildQt6Tools=ON
      ]

      # Enable Qt/VTK tools
      # args << "-DbuildQt=ON"

      # Configure Qt6 paths
      # args << "-DQt6_DIR=#{Formula["qt@6"].opt_lib}/cmake/Qt6"

      # Configure VTK paths
      # args << "-DVTK_DIR=#{Formula["vtk"].opt_lib}/cmake/vtk"

      # Enable VTK modules with Qt GUI support
      # args << "-DVTK_QT_VERSION=6"
      # args << "-DVTK_GROUP_ENABLE_Qt=YES"
      # args << "-DVTK_MODULE_ENABLE_VTK_GUISupportQt=YES"
      # args << "-DVTK_MODULE_ENABLE_VTK_ViewsQt=YES"
      # args << "-DVTK_MODULE_ENABLE_VTK_GUISupportQtQuick=YES"

      system "cmake", *args, *std_cmake_args, ".."
      system "make"
      system "make", "install"
    end
  end

  def caveats
    <<~EOS
      The MB-System graphical tools (MBedit, MBnavedit, MBvelocitytool, MBgrdviz,
      MBeditviz) require X11, which must have been installed via XQuartz.

      To use the GMT modules included in MB-System (mbswath, mbcontour, mbgrdtiff)
      one must set the location of the MB-System library including those modules 
      in a gmt.conf file in each user's home directory. Execute:
        pushd ~ ; gmt set GMT_CUSTOM_LIBS "/opt/homebrew/lib/mbsystem.dylib" ; popd
      
      For more information and documentation, visit:
        https://www.mbari.org/technology/mb-system/

      To get help or report issues, use the MB-System discussion lists:
        http://listserver.mbari.org/sympa/info/mbsystem
    EOS
  end

  test do
    # Test that the main utilities are installed and can display version info
    system "#{bin}/mbformat", "-V"
    system "#{bin}/mbinfo", "--version"
    system "#{bin}/mbsystem", "-V"

    # mbgrdviz itself only links libmbview.dylib directly (no direct GL/GLU
    # reference), so check libmbview - that's where OpenGL is actually linked
    # - to confirm it's built against the pinned mb-mesa/mb-mesa-glu kegs, not
    # the standard mesa/mesa-glu formulae. If this ever regresses, mesa
    # 26.2.2's known rendering bugs (shifted 2D image, blank 3D perspective
    # view) will silently reappear - see CMakeLists.txt's macosUseMbMesa
    # option.
    if OS.mac?
      linkage = shell_output("otool -L #{lib}/libmbview.dylib")
      assert_match "mb-mesa/", linkage
      assert_match "mb-mesa-glu/", linkage
      refute_match "/mesa/", linkage
      refute_match "/mesa-glu/", linkage
    end
  end
end
